import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_card.dart';
import '../../../models/user_profile.dart';

class ProfileCompletionSection {
  const ProfileCompletionSection(this.label, this.isComplete);

  final String label;
  final bool isComplete;
}

class ProfileCompletionSummary {
  const ProfileCompletionSummary(this.sections);

  final List<ProfileCompletionSection> sections;

  factory ProfileCompletionSummary.fromProfile(UserProfile profile) {
    final preferences = profile.jobPreferences;
    return ProfileCompletionSummary([
      ProfileCompletionSection(
        'Personal details',
        profile.fullName.trim().isNotEmpty &&
            profile.email.trim().isNotEmpty &&
            (profile.phone?.trim().isNotEmpty ?? false) &&
            (profile.location?.trim().isNotEmpty ?? false),
      ),
      ProfileCompletionSection(
        'Skills',
        profile.skills.any((skill) => skill.trim().isNotEmpty),
      ),
      ProfileCompletionSection('Experience', profile.experiences.isNotEmpty),
      ProfileCompletionSection('Education', profile.education.isNotEmpty),
      ProfileCompletionSection(
        'Career preferences',
        preferences.targetRoles.isNotEmpty ||
            preferences.preferredLocations.isNotEmpty ||
            preferences.jobTypes.isNotEmpty ||
            preferences.minSalary != null,
      ),
    ]);
  }

  int get completedCount =>
      sections.where((section) => section.isComplete).length;

  int get percentage =>
      sections.isEmpty ? 0 : (completedCount * 100 / sections.length).round();

  List<String> get missingSections => sections
      .where((section) => !section.isComplete)
      .map((section) => section.label)
      .toList();
}

class ProfileCompletenessCard extends StatelessWidget {
  const ProfileCompletenessCard({
    super.key,
    required this.profile,
    this.onEdit,
  });

  final UserProfile profile;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final summary = ProfileCompletionSummary.fromProfile(profile);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Profile completeness',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${summary.completedCount} of ${summary.sections.length} profile areas complete',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Text(
                '${summary.percentage}%',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: AppColors.primaryGreen,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: summary.percentage / 100,
              minHeight: 9,
              backgroundColor: AppColors.lightGreen,
              color: AppColors.primaryGreen,
            ),
          ),
          const SizedBox(height: 12),
          if (summary.missingSections.isEmpty)
            const Text('All profile areas have information.')
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final section in summary.missingSections)
                  Chip(
                    avatar: const Icon(
                      Icons.add_circle_outline,
                      size: 16,
                      color: AppColors.warning,
                    ),
                    label: Text(section),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Calculated from the profile data currently available.',
                  style: TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 12,
                  ),
                ),
              ),
              if (onEdit != null)
                TextButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 17),
                  label: const Text('Complete profile'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
