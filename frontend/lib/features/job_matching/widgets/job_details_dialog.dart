import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/section_header.dart';
import '../../../models/job_listing.dart';

/// Modal dialog showing full job description, matched/missing skills, and apply/save actions.
class JobDetailsDialog extends StatelessWidget {
  const JobDetailsDialog({
    super.key,
    required this.job,
    required this.onApply,
    required this.onToggleSave,
  });

  final JobListing job;
  final VoidCallback onApply;
  final VoidCallback onToggleSave;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  job.title,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 2),
                Text(
                  '${job.companyName} • ${job.location}',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          StatusBadge(label: '${job.matchPercentage.round()}% Match'),
        ],
      ),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  Chip(label: Text(job.jobType)),
                  Chip(label: Text(job.workMode)),
                  if (job.salaryRange != null && job.salaryRange!.isNotEmpty)
                    Chip(label: Text(job.salaryRange!)),
                  if (job.postedAt != null)
                    Chip(
                      label: Text(
                        'Posted ${Formatters.shortDate(job.postedAt!)}',
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                'Role Description',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(
                job.description,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              if (job.requiredSkills.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  'Required Skills',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final s in job.requiredSkills) Chip(label: Text(s)),
                  ],
                ),
              ],
              if (job.missingSkills.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  'Skills to Highlight / Develop',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final s in job.missingSkills)
                      Chip(
                        backgroundColor: AppColors.warningSurface,
                        labelStyle: const TextStyle(
                          color: AppColors.warning,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                        label: Text(s),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
        OutlinedButton.icon(
          onPressed: () {
            onToggleSave();
            Navigator.of(context).pop();
          },
          icon: Icon(
            job.isSaved
                ? Icons.bookmark_rounded
                : Icons.bookmark_outline_rounded,
            size: 18,
          ),
          label: Text(job.isSaved ? 'Saved' : 'Save Job'),
        ),
        FilledButton.icon(
          onPressed: job.isApplied
              ? null
              : () {
                  onApply();
                  Navigator.of(context).pop();
                },
          icon: const Icon(Icons.send_rounded, size: 17),
          label: Text(job.isApplied ? 'Applied' : 'Apply Now'),
        ),
      ],
    );
  }
}
