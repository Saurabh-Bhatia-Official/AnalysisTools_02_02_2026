import 'package:desktop_drop/desktop_drop.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/utils/file_opener.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/section_header.dart';
import '../providers/resume_provider.dart';

/// Module 2: Resume Upload interface with desktop drag-and-drop and mobile file picker.
class ResumeUploadScreen extends ConsumerStatefulWidget {
  const ResumeUploadScreen({super.key});

  @override
  ConsumerState<ResumeUploadScreen> createState() => _ResumeUploadScreenState();
}

class _ResumeUploadScreenState extends ConsumerState<ResumeUploadScreen> {
  bool _isDragging = false;

  Future<void> _pickFile() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'docx'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;

    final picked = result.files.first;
    ref
        .read(resumeUploadProvider.notifier)
        .selectFile(
          fileName: picked.name,
          sizeBytes: picked.size,
          filePath: picked.path,
          bytes: picked.bytes,
        );
  }

  Future<void> _handleDrop(DropDoneDetails details) async {
    setState(() => _isDragging = false);
    if (details.files.isEmpty) return;

    final file = details.files.first;
    final bytes = await file.readAsBytes();
    ref
        .read(resumeUploadProvider.notifier)
        .selectFile(
          fileName: file.name,
          sizeBytes: bytes.length,
          filePath: file.path,
          bytes: bytes,
        );
  }

  Future<void> _uploadAndOptionallyAnalyze({bool runAnalysis = false}) async {
    final uploaded = await ref
        .read(resumeUploadProvider.notifier)
        .uploadSelectedFile();
    if (uploaded == null || !mounted) return;

    if (runAnalysis) {
      context.go(AppRoutes.analysis, extra: uploaded.id);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${uploaded.fileName} uploaded successfully.')),
      );
    }
  }

  bool get _useDesktopDrop => !WidgetsBinding.instance.runtimeType
      .toString()
      .contains('TestWidgetsFlutterBinding');

  @override
  Widget build(BuildContext context) {
    final padding = Responsive.pagePadding(context);
    final uploadState = ref.watch(resumeUploadProvider);
    final resumesAsync = ref.watch(resumesProvider);
    final selectedFile = uploadState.selectedFile;

    return SingleChildScrollView(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: uploadState.replacingResumeId != null
                ? 'Replace Resume Document'
                : 'Upload Your Resume',
            subtitle: 'Upload a resume to keep it on file or optionally analyze it for a specific job. PDF and DOCX up to 5 MB.',
            trailing: OutlinedButton.icon(
              onPressed: () => context.go(AppRoutes.myResumes),
              icon: const Icon(Icons.folder_open_outlined, size: 18),
              label: const Text('My Resumes'),
            ),
          ),
          const SizedBox(height: 22),

          LayoutBuilder(
            builder: (context, constraints) {
              final twoColumn = constraints.maxWidth >= 900;

              final uploadCard = AppCard(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Builder(
                      builder: (context) {
                        final dropZone = InkWell(
                          onTap: uploadState.isUploading ? null : _pickFile,
                          borderRadius: BorderRadius.circular(16),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 42,
                            ),
                            decoration: BoxDecoration(
                              color: _isDragging
                                  ? AppColors.lightGreen
                                  : AppColors.surfaceSubtle,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: _isDragging
                                    ? AppColors.primaryGreen
                                    : AppColors.borderStrong,
                                width: _isDragging ? 2 : 1.5,
                              ),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 64,
                                  height: 64,
                                  decoration: BoxDecoration(
                                    color: AppColors.lightGreen,
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                  child: const Icon(
                                    Icons.cloud_upload_outlined,
                                    color: AppColors.primaryGreen,
                                    size: 32,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  Responsive.isMobile(context)
                                      ? 'Tap to select your resume file'
                                      : 'Drag and drop your resume here, or click to browse',
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Accepts .pdf and .docx up to 5 MB',
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                                const SizedBox(height: 18),
                                FilledButton.icon(
                                  onPressed: uploadState.isUploading
                                      ? null
                                      : _pickFile,
                                  icon: const Icon(
                                    Icons.attach_file_rounded,
                                    size: 18,
                                  ),
                                  label: const Text('Choose File'),
                                ),
                              ],
                            ),
                          ),
                        );

                        if (!_useDesktopDrop) return dropZone;
                        return DropTarget(
                          onDragEntered: (_) =>
                              setState(() => _isDragging = true),
                          onDragExited: (_) =>
                              setState(() => _isDragging = false),
                          onDragDone: _handleDrop,
                          child: dropZone,
                        );
                      },
                    ),

                    if (uploadState.validationError != null) ...[
                      const SizedBox(height: 16),
                      _InlineNoticeBanner(
                        icon: Icons.warning_amber_rounded,
                        color: AppColors.error,
                        backgroundColor: AppColors.errorSurface,
                        message: uploadState.validationError!,
                      ),
                    ],

                    if (selectedFile != null) ...[
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.mintTint,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.borderStrong),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: AppColors.white,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(
                                    Icons.description_rounded,
                                    color: AppColors.primaryGreen,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        selectedFile.fileName,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleSmall,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${selectedFile.extension.toUpperCase()} • ${Formatters.fileSize(selectedFile.sizeBytes)}'
                                        '${selectedFile.selectedAt != null ? ' • Selected ${Formatters.shortDate(selectedFile.selectedAt!)}' : ''}',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                if (selectedFile.filePath != null) ...[
                                  OutlinedButton.icon(
                                    onPressed: () async {
                                      final opened = await openLocalFileInViewer(
                                        selectedFile.filePath,
                                      );
                                      if (!opened && context.mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Unable to open file in native viewer.',
                                            ),
                                          ),
                                        );
                                      }
                                    },
                                    icon: const Icon(
                                      Icons.open_in_new_rounded,
                                      size: 17,
                                    ),
                                    label: const Text('Open'),
                                  ),
                                  const SizedBox(width: 8),
                                ],
                                OutlinedButton.icon(
                                  onPressed: uploadState.isUploading
                                      ? null
                                      : _pickFile,
                                  icon: const Icon(
                                    Icons.swap_horiz_rounded,
                                    size: 17,
                                  ),
                                  label: const Text('Replace'),
                                ),
                                const SizedBox(width: 8),
                                IconButton(
                                  tooltip: 'Remove selected file',
                                  onPressed: uploadState.isUploading
                                      ? null
                                      : () => ref
                                            .read(resumeUploadProvider.notifier)
                                            .removeSelectedFile(),
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    color: AppColors.error,
                                  ),
                                ),
                              ],
                            ),
                            if (uploadState.isUploading ||
                                uploadState.uploadProgress > 0) ...[
                              const SizedBox(height: 14),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    uploadState.isUploading
                                        ? 'Uploading to Career Portal API...'
                                        : 'Upload complete',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall,
                                  ),
                                  Text(
                                    '${(uploadState.uploadProgress * 100).round()}%',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelMedium
                                        ?.copyWith(color: AppColors.darkGreen),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: LinearProgressIndicator(
                                  value: uploadState.uploadProgress,
                                  minHeight: 8,
                                  backgroundColor: AppColors.white,
                                  color: AppColors.primaryGreen,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 12,
                        runSpacing: 10,
                        children: [
                          FilledButton.icon(
                            onPressed: uploadState.isUploading
                                ? null
                                : () => _uploadAndOptionallyAnalyze(
                                    runAnalysis: true,
                                  ),
                            icon: const Icon(
                              Icons.auto_awesome_rounded,
                              size: 18,
                            ),
                            label: const Text('Upload & Analyze (Optional)'),
                          ),
                          OutlinedButton.icon(
                            onPressed: uploadState.isUploading
                                ? null
                                : () => _uploadAndOptionallyAnalyze(
                                    runAnalysis: false,
                                  ),
                            icon: const Icon(
                              Icons.cloud_done_outlined,
                              size: 18,
                            ),
                            label: const Text('Upload Only'),
                          ),
                        ],
                      ),
                    ],

                    if (uploadState.uploadError != null) ...[
                      const SizedBox(height: 16),
                      _InlineNoticeBanner(
                        icon: Icons.cloud_off_rounded,
                        color: AppColors.error,
                        backgroundColor: AppColors.errorSurface,
                        message: uploadState.uploadError!,
                      ),
                    ],

                    if (uploadState.lastUploadedResume != null) ...[
                      const SizedBox(height: 16),
                      _InlineNoticeBanner(
                        icon: Icons.check_circle_outline_rounded,
                        color: AppColors.darkGreen,
                        backgroundColor: AppColors.lightGreen,
                        message:
                            'Uploaded "${uploadState.lastUploadedResume!.fileName}" successfully.',
                      ),
                    ],
                  ],
                ),
              );

              final guidelinesCard = AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Upload Checklist',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 14),
                    const _ChecklistRow(
                      icon: Icons.picture_as_pdf_outlined,
                      title: 'ATS-Friendly Format',
                      subtitle: 'Use standard PDF or DOCX documents without flattened images.',
                    ),
                    const SizedBox(height: 12),
                    const _ChecklistRow(
                      icon: Icons.straighten_rounded,
                      title: '5 MB File Size Limit',
                      subtitle: 'Client-side validation ensures fast and reliable upload.',
                    ),
                    const SizedBox(height: 12),
                    const _ChecklistRow(
                      icon: Icons.lock_outline_rounded,
                      title: 'API-Synced Storage',
                      subtitle: 'Files are sent securely via multipart upload to your backend.',
                    ),
                    const Divider(height: 28),
                    Text(
                      'Synced Resumes (${resumesAsync.value?.length ?? 0})',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 8),
                    if ((resumesAsync.value ?? const []).isEmpty)
                      Text(
                        'No resumes synced from the backend yet.',
                        style: Theme.of(context).textTheme.bodySmall,
                      )
                    else
                      for (final r in resumesAsync.value!.take(3))
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.check_circle_outline_rounded,
                                size: 16,
                                color: AppColors.primaryGreen,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  r.fileName,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ),
                            ],
                          ),
                        ),
                  ],
                ),
              );

              if (!twoColumn) {
                return Column(
                  children: [
                    uploadCard,
                    const SizedBox(height: 16),
                    guidelinesCard,
                  ],
                );
              }

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 7, child: uploadCard),
                  const SizedBox(width: 20),
                  Expanded(flex: 4, child: guidelinesCard),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ChecklistRow extends StatelessWidget {
  const _ChecklistRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.lightGreen,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: AppColors.primaryGreen, size: 19),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 2),
              Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ],
    );
  }
}

class _InlineNoticeBanner extends StatelessWidget {
  const _InlineNoticeBanner({
    required this.icon,
    required this.color,
    required this.backgroundColor,
    required this.message,
  });

  final IconData icon;
  final Color color;
  final Color backgroundColor;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: color,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
