import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/services/api_exception.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/section_header.dart';
import '../../../models/resume_document.dart';
import '../../../repositories/repositories_provider.dart';
import '../../resume_analysis/providers/analysis_provider.dart';
import '../providers/resume_provider.dart';

/// Displays all resumes stored on the user's account with analyze, replace, and delete actions.
class MyResumesScreen extends ConsumerWidget {
  const MyResumesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final padding = Responsive.pagePadding(context);
    final resumesAsync = ref.watch(resumesProvider);

    return SingleChildScrollView(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'My Resumes',
            subtitle: 'Manage your uploaded resume documents, run AI scans, or replace files.',
            trailing: FilledButton.icon(
              onPressed: () {
                ref
                    .read(resumeUploadProvider.notifier)
                    .setReplacingResumeId(null);
                context.go(AppRoutes.uploadResume);
              },
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Upload New Resume'),
            ),
          ),
          const SizedBox(height: 20),
          resumesAsync.when(
            loading: () =>
                const LoadingStateView(message: 'Loading your resumes...'),
            error: (err, _) => ErrorStateView(
              message: err.toString(),
              onRetry: () => ref.read(resumesProvider.notifier).refresh(),
              onOpenSettings: () => context.go(AppRoutes.settings),
            ),
            data: (resumes) {
              if (resumes.isEmpty) {
                return EmptyStateView(
                  icon: Icons.description_outlined,
                  title: 'No Resumes Found',
                  message: 'Upload a PDF, DOC, or DOCX resume to store it in your Career Portal profile and run AI ATS analysis.',
                  actionLabel: 'Upload Resume',
                  onAction: () => context.go(AppRoutes.uploadResume),
                );
              }

              return Column(
                children: [
                  for (final doc in resumes) ...[
                    AppCard(
                      padding: const EdgeInsets.all(18),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final compact = constraints.maxWidth < 620;
                          final info = Row(
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: AppColors.lightGreen,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.description_outlined,
                                  color: AppColors.primaryGreen,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      doc.fileName,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 4),
                                    Wrap(
                                      spacing: 10,
                                      runSpacing: 6,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        Text(
                                          '${doc.fileType.toUpperCase()} • ${Formatters.fileSize(doc.fileSizeBytes)}',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall,
                                        ),
                                        Text(
                                          'Uploaded ${Formatters.shortDate(doc.uploadedAt)}',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall,
                                        ),
                                        if (doc.latestAtsScore != null)
                                          StatusBadge(
                                            label:
                                                'ATS ${doc.latestAtsScore!.round()}%',
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          );

                          final actions = Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              OutlinedButton.icon(
                                onPressed: () =>
                                    _showResumeDetails(context, doc),
                                icon: const Icon(
                                  Icons.preview_outlined,
                                  size: 16,
                                ),
                                label: const Text('Preview details'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () async {
                                  final messenger = ScaffoldMessenger.of(
                                    context,
                                  );
                                  try {
                                    final bytes = await ref
                                        .read(resumeRepositoryProvider)
                                        .downloadResume(doc.id);
                                    if (!context.mounted) return;
                                    await FilePicker.saveFile(
                                      fileName: doc.fileName,
                                      type: FileType.custom,
                                      allowedExtensions: [doc.fileType],
                                      bytes: bytes,
                                    );
                                  } on ApiException catch (error) {
                                    if (context.mounted) {
                                      messenger.showSnackBar(
                                        SnackBar(content: Text(error.message)),
                                      );
                                    }
                                  } on PlatformException catch (error) {
                                    if (context.mounted) {
                                      messenger.showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            error.message ?? 'Unable to save the downloaded resume.',
                                          ),
                                        ),
                                      );
                                    }

                                    void _showResumeDetails(
                                      BuildContext context,
                                      ResumeDocument document,
                                    ) {
                                      showDialog<void>(
                                        context: context,
                                        builder: (context) => AlertDialog(
                                          title: const Text('Resume record'),
                                          content: SizedBox(
                                            width: 420,
                                            child: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  document.fileName,
                                                  style: Theme.of(context)
                                                      .textTheme
                                                      .titleMedium,
                                                ),
                                                const SizedBox(height: 12),
                                                Text(
                                                  'Type: ${document.fileType.toUpperCase()}',
                                                ),
                                                Text(
                                                  'Size: ${Formatters.fileSize(document.fileSizeBytes)}',
                                                ),
                                                Text(
                                                  'Uploaded: ${Formatters.dateTime(document.uploadedAt)}',
                                                ),
                                                const SizedBox(height: 12),
                                                const Text(
                                                  'The API does not return document text for an in-app preview. Download the file to inspect its contents.',
                                                ),
                                              ],
                                            ),
                                          ),
                                          actions: [
                                            TextButton(
                                              onPressed: () =>
                                                  Navigator.pop(context),
                                              child: const Text('Close'),
                                            ),
                                          ],
                                        ),
                                      );
                                    }
                                  }
                                },
                                icon: const Icon(
                                  Icons.download_outlined,
                                  size: 16,
                                ),
                                label: const Text('Download'),
                              ),
                              FilledButton.icon(
                                onPressed: () async {
                                  await ref
                                      .read(analysisProvider.notifier)
                                      .analyzeResume(doc.id);
                                  if (context.mounted) {
                                    context.go(AppRoutes.analysis);
                                  }
                                },
                                icon: const Icon(
                                  Icons.auto_awesome_outlined,
                                  size: 16,
                                ),
                                label: const Text('Analyze'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () {
                                  ref
                                      .read(resumeUploadProvider.notifier)
                                      .setReplacingResumeId(doc.id);
                                  context.go(AppRoutes.uploadResume);
                                },
                                icon: const Icon(
                                  Icons.swap_horiz_rounded,
                                  size: 16,
                                ),
                                label: const Text('Replace'),
                              ),
                              IconButton(
                                tooltip: 'Delete resume',
                                onPressed: () async {
                                  final err = await ref
                                      .read(resumesProvider.notifier)
                                      .deleteResume(doc.id);
                                  if (context.mounted && err != null) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text(err)),
                                    );
                                  }
                                },
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  color: AppColors.error,
                                ),
                              ),
                            ],
                          );

                          if (compact) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                info,
                                const SizedBox(height: 14),
                                actions,
                              ],
                            );
                          }
                          return Row(
                            children: [
                              Expanded(child: info),
                              const SizedBox(width: 16),
                              actions,
                            ],
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  void _showResumeDetails(BuildContext context, ResumeDocument document) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Resume record'),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                document.fileName,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              Text('Type: ${document.fileType.toUpperCase()}'),
              Text('Size: ${Formatters.fileSize(document.fileSizeBytes)}'),
              Text('Uploaded: ${Formatters.dateTime(document.uploadedAt)}'),
              const SizedBox(height: 12),
              const Text(
                'The API does not return document text for an in-app preview. Download the file to inspect its contents.',
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
