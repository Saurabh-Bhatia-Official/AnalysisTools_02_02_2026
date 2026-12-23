import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/app_routes.dart';
import '../../../core/utils/formatters.dart';
import '../../../models/job_listing.dart';
import '../../resume_upload/providers/resume_provider.dart';

class DirectApplySelection {
  const DirectApplySelection({this.resumeId});

  final String? resumeId;
}

class DirectApplyDialog extends ConsumerStatefulWidget {
  const DirectApplyDialog({super.key, required this.job});

  final JobListing job;

  @override
  ConsumerState<DirectApplyDialog> createState() => _DirectApplyDialogState();
}

class _DirectApplyDialogState extends ConsumerState<DirectApplyDialog> {
  String? _resumeChoice;
  bool _confirmed = false;

  @override
  Widget build(BuildContext context) {
    final resumes = ref.watch(resumesProvider);
    return AlertDialog(
      title: const Text('Apply directly'),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.job.title,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Text(widget.job.companyName),
              const SizedBox(height: 16),
              Text(
                'Choose a resume',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              resumes.when(
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 18),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, _) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Could not load resumes: $error'),
                    TextButton.icon(
                      onPressed: () => ref.invalidate(resumesProvider),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                    ),
                  ],
                ),
                data: (items) {
                  final selected =
                      items.any((resume) => resume.id == _resumeChoice)
                      ? _resumeChoice!
                      : (items.isNotEmpty ? items.first.id : '');
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      DropdownButtonFormField<String>(
                        initialValue: selected,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Resume for this application',
                        ),
                        items: [
                          const DropdownMenuItem(
                            value: '',
                            child: Text('Use the API default selection'),
                          ),
                          for (final resume in items)
                            DropdownMenuItem(
                              value: resume.id,
                              child: Text(
                                '${resume.fileName} · ${Formatters.fileSize(resume.fileSizeBytes)}',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (value) =>
                            setState(() => _resumeChoice = value),
                      ),
                      if (items.isEmpty) ...[
                        const SizedBox(height: 8),
                        const Text(
                          'No resume records were returned. The application API may require a resume.',
                        ),
                        TextButton.icon(
                          onPressed: () {
                            Navigator.of(context).pop();
                            context.go(AppRoutes.uploadResume);
                          },
                          icon: const Icon(Icons.upload_file_outlined),
                          label: const Text('Upload a resume'),
                        ),
                      ],
                    ],
                  );
                },
              ),
              const SizedBox(height: 8),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _confirmed,
                onChanged: (value) =>
                    setState(() => _confirmed = value ?? false),
                title: const Text('Confirm application submission'),
                subtitle: const Text(
                  'Your application will be sent to the job portal for processing.',
                ),
                controlAffinity: ListTileControlAffinity.leading,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton.icon(
          onPressed:
              _confirmed &&
                  resumes.hasValue &&
                  !resumes.hasError &&
                  !resumes.isLoading
              ? () => Navigator.of(context).pop(
                  DirectApplySelection(
                    resumeId: _resumeChoice == null || _resumeChoice!.isEmpty
                        ? null
                        : _resumeChoice,
                  ),
                )
              : null,
          icon: const Icon(Icons.send_outlined),
          label: const Text('Submit application'),
        ),
      ],
    );
  }
}
