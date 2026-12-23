import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/services/api_exception.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/section_header.dart';
import '../../../repositories/repositories_provider.dart';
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
                  message: 'Upload a PDF or DOCX resume to store it in your Career Portal profile and run AI ATS analysis.',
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
                                        Text(
                                          'Version ${doc.versionNumber}',
                                          style: Theme.of(context).textTheme.bodySmall,
                                        ),
                                        if (doc.isDefault)
                                          const StatusBadge(label: 'Default'),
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
                              if (!doc.isDefault)
                                OutlinedButton.icon(
                                  onPressed: () async {
                                    final error = await ref
                                        .read(resumesProvider.notifier)
                                        .setDefaultResume(doc.id);
                                    if (context.mounted && error != null) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(content: Text(error)),
                                      );
                                    }
                                  },
                                  icon: const Icon(Icons.star_border_rounded, size: 16),
                                  label: const Text('Set default'),
                                ),
                              OutlinedButton.icon(
                                onPressed: () async {
                                  final messenger = ScaffoldMessenger.of(context);
                                  try {
                                    final preview = await ref
                                        .read(resumeRepositoryProvider)
                                        .previewResumeText(doc.id);
                                    if (!context.mounted) return;
                                    final text = preview['text']?.toString() ?? '';
                                    final truncated = preview['truncated'] == true;
                                    final chars = preview['characterCount'] ?? text.length;
                                    await showDialog<void>(
                                      context: context,
                                      builder: (ctx) => AlertDialog(
                                        title: Text('Preview: ${doc.fileName}'),
                                        content: SizedBox(
                                          width: 640,
                                          height: 420,
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'Version ${preview['versionNumber'] ?? doc.versionNumber} • $chars characters'
                                                '${truncated ? ' (truncated to 20,000)' : ''}',
                                                style: Theme.of(ctx).textTheme.bodySmall,
                                              ),
                                              const SizedBox(height: 10),
                                              Expanded(
                                                child: SingleChildScrollView(
                                                  child: SelectableText(
                                                    text.isEmpty
                                                        ? 'No extractable text found in this document.'
                                                        : text,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () => Navigator.of(ctx).pop(),
                                            child: const Text('Close'),
                                          ),
                                        ],
                                      ),
                                    );
                                  } on ApiException catch (error) {
                                    if (context.mounted) {
                                      messenger.showSnackBar(
                                        SnackBar(content: Text(error.message)),
                                      );
                                    }
                                  }
                                },
                                icon: const Icon(Icons.visibility_outlined, size: 16),
                                label: const Text('Preview'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () async {
                                  final messenger = ScaffoldMessenger.of(context);
                                  final controller = TextEditingController(
                                    text: 'Pinned v${doc.versionNumber}',
                                  );
                                  final label = await showDialog<String>(
                                    context: context,
                                    builder: (ctx) => AlertDialog(
                                      title: const Text('Pin resume version'),
                                      content: TextField(
                                        controller: controller,
                                        decoration: const InputDecoration(
                                          labelText: 'Pin label',
                                          hintText: 'e.g. Sent to Acme Corp',
                                        ),
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () => Navigator.of(ctx).pop(),
                                          child: const Text('Cancel'),
                                        ),
                                        FilledButton(
                                          onPressed: () =>
                                              Navigator.of(ctx).pop(controller.text.trim()),
                                          child: const Text('Pin'),
                                        ),
                                      ],
                                    ),
                                  );
                                  controller.dispose();
                                  if (label == null) return;
                                  try {
                                    await ref
                                        .read(resumeRepositoryProvider)
                                        .pinResumeVersion(doc.id, label: label);
                                    if (context.mounted) {
                                      messenger.showSnackBar(
                                        const SnackBar(
                                          content: Text('Resume version pinned (immutable).'),
                                        ),
                                      );
                                    }
                                  } on ApiException catch (error) {
                                    if (context.mounted) {
                                      messenger.showSnackBar(
                                        SnackBar(content: Text(error.message)),
                                      );
                                    }
                                  }
                                },
                                icon: const Icon(Icons.push_pin_outlined, size: 16),
                                label: const Text('Pin'),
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
                                  }
                                },
                                icon: const Icon(
                                  Icons.download_outlined,
                                  size: 16,
                                ),
                                label: const Text('Download'),
                              ),
                              FilledButton.icon(
                                onPressed: () => context.go(
                                  AppRoutes.analysis,
                                  extra: doc.id,
                                ),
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
}
