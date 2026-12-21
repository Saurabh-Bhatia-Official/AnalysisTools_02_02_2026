import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/section_header.dart';
import '../../../models/job_listing.dart';

/// Reusable job listing card displaying company logo, location, skills, match %, and actions.
class JobCard extends StatelessWidget {
  const JobCard({
    super.key,
    required this.job,
    required this.onViewDetails,
    required this.onApply,
    required this.onToggleSave,
  });

  final JobListing job;
  final VoidCallback onViewDetails;
  final VoidCallback onApply;
  final VoidCallback onToggleSave;

  @override
  Widget build(BuildContext context) {
    final matchColor = job.matchPercentage >= 75
        ? AppColors.darkGreen
        : job.matchPercentage >= 50
        ? AppColors.warning
        : AppColors.secondaryText;
    final matchSurface = job.matchPercentage >= 75
        ? AppColors.lightGreen
        : job.matchPercentage >= 50
        ? AppColors.warningSurface
        : AppColors.surfaceSubtle;

    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _CompanyLogo(
                companyName: job.companyName,
                logoUrl: job.companyLogoUrl,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      job.title,
                      style: Theme.of(context).textTheme.titleMedium,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      job.companyName,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryText,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusBadge(
                label: '${job.matchPercentage.round()}% Match',
                color: matchColor,
                backgroundColor: matchSurface,
                icon: Icons.auto_awesome_rounded,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 14,
            runSpacing: 6,
            children: [
              _MetaChip(icon: Icons.location_on_outlined, label: job.location),
              _MetaChip(icon: Icons.work_outline_rounded, label: job.jobType),
              _MetaChip(icon: Icons.laptop_mac_outlined, label: job.workMode),
              if (job.salaryRange != null && job.salaryRange!.isNotEmpty)
                _MetaChip(
                  icon: Icons.payments_outlined,
                  label: job.salaryRange!,
                ),
            ],
          ),
          if (job.requiredSkills.isNotEmpty) ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final skill in job.requiredSkills.take(5))
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceSubtle,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(
                      skill,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: AppColors.primaryText,
                      ),
                    ),
                  ),
                if (job.requiredSkills.length > 5)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.lightGreen,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Text(
                      '+${job.requiredSkills.length - 5} more',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.darkGreen,
                      ),
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              OutlinedButton.icon(
                onPressed: onViewDetails,
                icon: const Icon(Icons.visibility_outlined, size: 17),
                label: const Text('View Details'),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: job.isSaved ? 'Remove from saved' : 'Save job',
                    onPressed: onToggleSave,
                    icon: Icon(
                      job.isSaved
                          ? Icons.bookmark_rounded
                          : Icons.bookmark_outline_rounded,
                      color: job.isSaved
                          ? AppColors.primaryGreen
                          : AppColors.secondaryText,
                    ),
                  ),
                  const SizedBox(width: 6),
                  FilledButton.icon(
                    onPressed: job.isApplied ? null : onApply,
                    icon: Icon(
                      job.isApplied
                          ? Icons.check_rounded
                          : Icons.send_rounded,
                      size: 16,
                    ),
                    label: Text(job.isApplied ? 'Applied' : 'Apply Now'),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CompanyLogo extends StatelessWidget {
  const _CompanyLogo({required this.companyName, this.logoUrl});

  final String companyName;
  final String? logoUrl;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: AppColors.lightGreen,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: logoUrl != null && logoUrl!.isNotEmpty
          ? Image.network(
              logoUrl!,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _InitialsFallback(companyName),
            )
          : _InitialsFallback(companyName),
    );
  }
}

class _InitialsFallback extends StatelessWidget {
  const _InitialsFallback(this.companyName);
  final String companyName;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        Formatters.initials(companyName),
        style: const TextStyle(
          color: AppColors.darkGreen,
          fontWeight: FontWeight.w800,
          fontSize: 16,
        ),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: AppColors.secondaryText),
        const SizedBox(width: 5),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
