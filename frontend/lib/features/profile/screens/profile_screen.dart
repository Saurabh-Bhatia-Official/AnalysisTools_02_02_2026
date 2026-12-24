import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/metric_stat_card.dart';
import '../../../core/widgets/section_header.dart';
import '../../../models/user_profile.dart';
import '../../dashboard/providers/dashboard_provider.dart';
import '../providers/profile_provider.dart';
import '../widgets/edit_profile_dialog.dart';

/// Module 7: Authenticated user profile management and career statistics view.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<void> _editProfile(
    BuildContext context,
    WidgetRef ref,
    UserProfile profile, {
    int initialTab = 0,
  }) async {
    final updated = await showDialog<UserProfile>(
      context: context,
      builder: (_) => EditProfileDialog(
        profile: profile,
        initialTab: initialTab,
      ),
    );
    if (updated == null) return;

    final err = await ref.read(profileProvider.notifier).updateProfile(updated);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(err ?? 'Profile updated successfully.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final padding = Responsive.pagePadding(context);
    final profileAsync = ref.watch(profileProvider);
    final stats = ref.watch(dashboardStatsProvider).value;

    return SingleChildScrollView(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Profile Management',
            subtitle:
                'Authenticated candidate profile, job preferences, skills, experience, and education.',
            trailing: Wrap(
              spacing: 10,
              children: [
                OutlinedButton.icon(
                  onPressed: () => context.go(AppRoutes.settings),
                  icon: const Icon(Icons.settings_outlined, size: 18),
                  label: const Text('Settings'),
                ),
                if (profileAsync.value != null)
                  FilledButton.icon(
                    onPressed: () =>
                        _editProfile(context, ref, profileAsync.value!),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Edit Profile'),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Dashboard Statistics Strip
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final cols = width >= 820 ? 3 : 1;
              const spacing = 14.0;
              final cardWidth = (width - (cols - 1) * spacing) / cols;

              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  SizedBox(
                    width: cardWidth,
                    child: MetricStatCard(
                      label: 'Total Resumes',
                      value: '${stats?.totalResumes ?? 0}',
                      icon: Icons.description_outlined,
                      onTap: () => context.go(AppRoutes.myResumes),
                    ),
                  ),
                  SizedBox(
                    width: cardWidth,
                    child: MetricStatCard(
                      label: 'Applied Jobs',
                      value: '${stats?.appliedJobs ?? 0}',
                      icon: Icons.fact_check_outlined,
                      accentColor: AppColors.info,
                      accentSurface: AppColors.infoSurface,
                      onTap: () => context.go(AppRoutes.appliedJobs),
                    ),
                  ),
                  SizedBox(
                    width: cardWidth,
                    child: MetricStatCard(
                      label: 'Saved Jobs',
                      value: '${stats?.savedJobs ?? 0}',
                      icon: Icons.bookmark_outline_rounded,
                      accentColor: AppColors.warning,
                      accentSurface: AppColors.warningSurface,
                      onTap: () => context.go(AppRoutes.savedJobs),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 20),

          profileAsync.when(
            loading: () => const LoadingStateView(
              message: 'Loading authenticated user profile...',
            ),
            error: (err, _) => ErrorStateView(
              message: err.toString(),
              onRetry: () => ref.read(profileProvider.notifier).refresh(),
              onOpenSettings: () => context.go(AppRoutes.settings),
            ),
            data: (profile) {
              if (profile == null) {
                return EmptyStateView(
                  icon: Icons.person_outline_rounded,
                  title: 'Sign In to Load Your Profile',
                  message:
                      'Profile details, job preferences, skills, experience, and education come exclusively from your authenticated Career Portal account.',
                  actionLabel: 'Sign In / Create Account',
                  onAction: () => context.go(AppRoutes.auth),
                  secondaryActionLabel: 'Open Settings',
                  onSecondaryAction: () => context.go(AppRoutes.settings),
                );
              }

              final completeness = profile.computeCompleteness();
              final hasLocalPhoto = !kIsWeb &&
                  profile.localPhotoPath != null &&
                  profile.localPhotoPath!.isNotEmpty &&
                  File(profile.localPhotoPath!).existsSync();
              final sortedEducation = profile.sortedEducation;
              final detailedSkills = profile.effectiveSkills;
              final totalYears = profile.totalExperienceYears;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppCard(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Profile Completeness',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                            ),
                            Text(
                              '${(profile.completionPercentage * 100).round()}%',
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(
                                    color: AppColors.primaryGreen,
                                    fontWeight: FontWeight.w800,
                                  ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            minHeight: 8,
                            value: profile.completionPercentage,
                            backgroundColor: AppColors.border,
                            color: AppColors.primaryGreen,
                          ),
                        ),
                        if (profile.incompleteProfileSections.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Text(
                            'Complete: ${profile.incompleteProfileSections.join(', ')}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  // Header Profile Card
                  AppCard(
                    padding: const EdgeInsets.all(24),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          radius: 36,
                          backgroundColor: AppColors.lightGreen,
                          backgroundImage: hasLocalPhoto
                              ? FileImage(File(profile.localPhotoPath!))
                              : (profile.avatarUrl != null &&
                                      profile.avatarUrl!.isNotEmpty
                                  ? NetworkImage(profile.avatarUrl!)
                                  : null),
                          child: !hasLocalPhoto &&
                                  (profile.avatarUrl == null ||
                                      profile.avatarUrl!.isEmpty)
                              ? Text(
                                  Formatters.initials(profile.fullName),
                                  style: const TextStyle(
                                    color: AppColors.darkGreen,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 22,
                                  ),
                                )
                              : null,
                        ),
                        const SizedBox(width: 18),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 10,
                                runSpacing: 6,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    profile.fullName,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.headlineMedium,
                                  ),
                                  Chip(
                                    backgroundColor: profile.isAvailableForWork
                                        ? AppColors.lightGreen
                                        : AppColors.surfaceSubtle,
                                    label: Text(
                                      profile.isAvailableForWork
                                          ? 'Available for Work'
                                          : 'Not Actively Looking',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: profile.isAvailableForWork
                                            ? AppColors.darkGreen
                                            : AppColors.secondaryText,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (profile.headline != null &&
                                  profile.headline!.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  profile.headline!,
                                  style: const TextStyle(
                                    color: AppColors.primaryGreen,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 15,
                                  ),
                                ),
                              ],
                              if (profile.summary != null &&
                                  profile.summary!.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Text(
                                  profile.summary!,
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ],
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 16,
                                runSpacing: 6,
                                children: [
                                  if (profile.showEmail)
                                    _ProfileMeta(
                                      icon: Icons.email_outlined,
                                      text: profile.email,
                                    ),
                                  if (profile.showPhone &&
                                      profile.phone != null &&
                                      profile.phone!.isNotEmpty)
                                    _ProfileMeta(
                                      icon: Icons.phone_outlined,
                                      text: profile.phone!,
                                    ),
                                  if (profile.location != null &&
                                      profile.location!.isNotEmpty)
                                    _ProfileMeta(
                                      icon: Icons.location_on_outlined,
                                      text: profile.location!,
                                    ),
                                  if (totalYears > 0)
                                    _ProfileMeta(
                                      icon: Icons.work_history_outlined,
                                      text:
                                          '${totalYears.toStringAsFixed(totalYears % 1 == 0 ? 0 : 1)} yrs exp',
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Module 06: Profile Completeness Tracker
                  AppCard(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Profile Completeness',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            Text(
                              '${completeness.percentage}%',
                              style: const TextStyle(
                                color: AppColors.primaryGreen,
                                fontWeight: FontWeight.w800,
                                fontSize: 18,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: completeness.percentage / 100.0,
                            minHeight: 10,
                            backgroundColor: AppColors.lightGreen,
                            color: AppColors.primaryGreen,
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (completeness.incompletePrompts.isEmpty)
                          const Text(
                            'Your profile is 100% complete and ready for top matches.',
                          )
                        else
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final item in completeness.incompletePrompts)
                                ActionChip(
                                  avatar: const Icon(
                                    Icons.add_circle_outline,
                                    size: 16,
                                    color: AppColors.primaryGreen,
                                  ),
                                  label: Text('${item.section}: ${item.prompt}'),
                                  onPressed: () {
                                    final tab = switch (item.section) {
                                      'Education' => 1,
                                      'Experience' => 2,
                                      'Skills' => 3,
                                      'Preferences' => 4,
                                      _ => 0,
                                    };
                                    _editProfile(
                                      context,
                                      ref,
                                      profile,
                                      initialTab: tab,
                                    );
                                  },
                                ),
                            ],
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Module 07: Local Profile Visibility & Privacy Controls
                  AppCard(
                    padding: const EdgeInsets.all(20),
                    child: Material(
                      color: Colors.transparent,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                        Text(
                          'Profile Visibility & Local Privacy',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 6),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Available for Job Opportunities'),
                          value: profile.isAvailableForWork,
                          onChanged: (v) => ref
                              .read(profileProvider.notifier)
                              .updateLocalPrivacy(isAvailableForWork: v),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Show Email Address on Profile'),
                          value: profile.showEmail,
                          onChanged: (v) => ref
                              .read(profileProvider.notifier)
                              .updateLocalPrivacy(showEmail: v),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Show Phone Number on Profile'),
                          value: profile.showPhone,
                          onChanged: (v) => ref
                              .read(profileProvider.notifier)
                              .updateLocalPrivacy(showPhone: v),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () async {
                                await ref
                                    .read(profileProvider.notifier)
                                    .resetLocalProfile();
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Local profile reset.'),
                                    ),
                                  );
                                }
                              },
                              icon: const Icon(Icons.restore_rounded, size: 18),
                              label: const Text('Reset Local Profile'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () async {
                                await ref
                                    .read(profileProvider.notifier)
                                    .clearDeviceCache();
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Device cache cleared.'),
                                    ),
                                  );
                                }
                              },
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.error,
                              ),
                              icon: const Icon(
                                Icons.cleaning_services_outlined,
                                size: 18,
                              ),
                              label: const Text('Clear Device Cache'),
                            ),
                          ],
                        ),
                      ],
                    ),
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Preferences + Skills
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final twoCol = constraints.maxWidth >= 860;
                      final prefsCard = AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Job Preferences',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 12),
                            _PrefRow(
                              label: 'Target Roles',
                              value: profile.jobPreferences.targetRoles.isEmpty
                                  ? 'Not specified'
                                  : profile.jobPreferences.targetRoles.join(
                                      ', ',
                                    ),
                            ),
                            const SizedBox(height: 8),
                            _PrefRow(
                              label: 'Preferred Locations',
                              value:
                                  profile
                                      .jobPreferences
                                      .preferredLocations
                                      .isEmpty
                                  ? 'Not specified'
                                  : profile.jobPreferences.preferredLocations
                                        .join(', '),
                            ),
                            const SizedBox(height: 8),
                            _PrefRow(
                              label: 'Work Mode',
                              value: profile.jobPreferences.workModes.isNotEmpty
                                  ? profile.jobPreferences.workModes.join(', ')
                                  : (profile.jobPreferences.remoteOnly
                                      ? 'Remote Only'
                                      : 'Flexible / Onsite / Hybrid'),
                            ),
                            if (profile.jobPreferences.minCompensationLpa !=
                                    null ||
                                profile.jobPreferences.maxCompensationLpa !=
                                    null) ...[
                              const SizedBox(height: 8),
                              _PrefRow(
                                label: 'Expected Compensation (LPA)',
                                value:
                                    '${profile.jobPreferences.minCompensationLpa ?? '-'} - ${profile.jobPreferences.maxCompensationLpa ?? '-'} LPA',
                              ),
                            ],
                            if (profile.jobPreferences.noticePeriod != null &&
                                profile.jobPreferences.noticePeriod!
                                    .isNotEmpty) ...[
                              const SizedBox(height: 8),
                              _PrefRow(
                                label: 'Notice Period',
                                value: profile.jobPreferences.noticePeriod!,
                              ),
                            ],
                          ],
                        ),
                      );

                      final skillsCard = AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Skills',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 12),
                            if (detailedSkills.isEmpty)
                              Text(
                                'No skills added to your profile yet.',
                                style: Theme.of(context).textTheme.bodyMedium,
                              )
                            else
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  for (final s in detailedSkills)
                                    Chip(
                                      avatar: s.isPrimary
                                          ? const Icon(
                                              Icons.star_rounded,
                                              size: 16,
                                              color: AppColors.warning,
                                            )
                                          : null,
                                      label: Text(
                                        '${s.name} (${s.category} • ${s.proficiency})',
                                      ),
                                    ),
                                ],
                              ),
                          ],
                        ),
                      );

                      if (!twoCol) {
                        return Column(
                          children: [
                            prefsCard,
                            const SizedBox(height: 16),
                            skillsCard,
                          ],
                        );
                      }
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: prefsCard),
                          const SizedBox(width: 20),
                          Expanded(child: skillsCard),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 18),

                  // Experience & Education
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final twoCol = constraints.maxWidth >= 860;
                      final expCard = AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Experience',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 12),
                            if (profile.experiences.isEmpty)
                              Text(
                                'No experience records found.',
                                style: Theme.of(context).textTheme.bodyMedium,
                              )
                            else
                              for (final e in profile.experiences)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${e.title} (${e.employmentType})',
                                        style: Theme.of(
                                          context,
                                        ).textTheme.titleSmall,
                                      ),
                                      Text(
                                        '${e.company} • ${e.period}${e.isCurrent ? ' • Current' : ''}',
                                        style: Theme.of(
                                          context,
                                        ).textTheme.bodySmall,
                                      ),
                                      if (e.description.isNotEmpty) ...[
                                        const SizedBox(height: 4),
                                        Text(e.description),
                                      ],
                                      for (final d in e.deliverables)
                                        Text('• $d',
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall),
                                    ],
                                  ),
                                ),
                          ],
                        ),
                      );

                      final eduCard = AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Education',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 12),
                            if (sortedEducation.isEmpty)
                              Text(
                                'No education records found.',
                                style: Theme.of(context).textTheme.bodyMedium,
                              )
                            else
                              for (final ed in sortedEducation)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${ed.degree}${ed.fieldOfStudy.isEmpty ? '' : ' in ${ed.fieldOfStudy}'}',
                                        style: Theme.of(
                                          context,
                                        ).textTheme.titleSmall,
                                      ),
                                      Text(
                                        '${ed.institution} • ${ed.period}'
                                        '${ed.grade != null ? ' • ${ed.scoreType}: ${ed.grade}' : ''}',
                                        style: Theme.of(
                                          context,
                                        ).textTheme.bodySmall,
                                      ),
                                      if (ed.achievements.isNotEmpty)
                                        Text(
                                          ed.achievements,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall,
                                        ),
                                    ],
                                  ),
                                ),
                          ],
                        ),
                      );

                      if (!twoCol) {
                        return Column(
                          children: [
                            expCard,
                            const SizedBox(height: 16),
                            eduCard,
                          ],
                        );
                      }
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: expCard),
                          const SizedBox(width: 20),
                          Expanded(child: eduCard),
                        ],
                      );
                    },
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ProfileMeta extends StatelessWidget {
  const _ProfileMeta({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: AppColors.secondaryText),
        const SizedBox(width: 6),
        Text(text, style: Theme.of(context).textTheme.bodyMedium),
      ],
    );
  }
}

class _PrefRow extends StatelessWidget {
  const _PrefRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 2),
        Text(value, style: Theme.of(context).textTheme.titleSmall),
      ],
    );
  }
}
