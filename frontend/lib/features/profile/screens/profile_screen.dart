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
import '../../../models/recruiter_profile.dart';
import '../../../models/user_profile.dart';
import '../../../repositories/repositories_provider.dart';
import '../../authentication/providers/auth_provider.dart';
import '../../dashboard/providers/dashboard_provider.dart';
import '../providers/platform_extensions_provider.dart';
import '../providers/profile_provider.dart';
import '../widgets/edit_profile_dialog.dart';

/// Module 7: Authenticated user profile management and career statistics view.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<void> _editProfile(
    BuildContext context,
    WidgetRef ref,
    UserProfile profile,
  ) async {
    final updated = await showDialog<UserProfile>(
      context: context,
      builder: (_) => EditProfileDialog(profile: profile),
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
    final auth = ref.watch(authProvider).value;
    final isAdmin = auth?.user?.role == 'ADMIN';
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
                if (profileAsync.value != null && !isAdmin)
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

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header Profile Card
                  AppCard(
                    padding: const EdgeInsets.all(24),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          radius: 36,
                          backgroundColor: AppColors.lightGreen,
                          backgroundImage:
                              profile.avatarUrl != null &&
                                  profile.avatarUrl!.isNotEmpty
                              ? NetworkImage(profile.avatarUrl!)
                              : null,
                          child:
                              profile.avatarUrl == null ||
                                  profile.avatarUrl!.isEmpty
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
                              Text(
                                profile.fullName,
                                style: Theme.of(
                                  context,
                                ).textTheme.headlineMedium,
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
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 16,
                                runSpacing: 6,
                                children: [
                                  _ProfileMeta(
                                    icon: Icons.email_outlined,
                                    text: profile.email,
                                  ),
                                  if (profile.phone != null &&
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
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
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
                              value: profile.jobPreferences.remoteOnly
                                  ? 'Remote Only'
                                  : 'Flexible / Onsite / Hybrid',
                            ),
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
                            if (profile.skills.isEmpty)
                              Text(
                                'No skills added to your profile yet.',
                                style: Theme.of(context).textTheme.bodyMedium,
                              )
                            else
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  for (final s in profile.skills)
                                    Chip(label: Text(s)),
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
                                        e.title,
                                        style: Theme.of(
                                          context,
                                        ).textTheme.titleSmall,
                                      ),
                                      Text(
                                        '${e.company} • ${e.period}',
                                        style: Theme.of(
                                          context,
                                        ).textTheme.bodySmall,
                                      ),
                                      if (e.description.isNotEmpty) ...[
                                        const SizedBox(height: 4),
                                        Text(e.description),
                                      ],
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
                            if (profile.education.isEmpty)
                              Text(
                                'No education records found.',
                                style: Theme.of(context).textTheme.bodyMedium,
                              )
                            else
                              for (final ed in profile.education)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        ed.degree,
                                        style: Theme.of(
                                          context,
                                        ).textTheme.titleSmall,
                                      ),
                                      Text(
                                        '${ed.institution} • ${ed.period}',
                                        style: Theme.of(
                                          context,
                                        ).textTheme.bodySmall,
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
          if (auth?.isAuthenticated == true && isAdmin) ...[
            const SizedBox(height: 20),
            const _RecruiterProfileCard(),
          ],
          if (auth?.isAuthenticated == true && !isAdmin) ...[
            const SizedBox(height: 20),
            const _EndorsementsCard(),
          ],
        ],
      ),
    );
  }
}

class _RecruiterProfileCard extends ConsumerWidget {
  const _RecruiterProfileCard();

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref,
    RecruiterProfile current,
  ) async {
    final nameCtrl = TextEditingController(text: current.fullName);
    final companyCtrl = TextEditingController(text: current.companyName ?? '');
    final titleCtrl = TextEditingController(text: current.title ?? '');
    final deptCtrl = TextEditingController(text: current.department ?? '');
    final locCtrl = TextEditingController(text: current.location ?? '');
    final webCtrl = TextEditingController(text: current.website ?? '');
    final phoneCtrl = TextEditingController(text: current.phone ?? '');
    final bioCtrl = TextEditingController(text: current.bio ?? '');

    final saved = await showDialog<RecruiterProfile>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Recruiter Profile'),
        content: SizedBox(
          width: 480,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Full Name')),
                TextField(controller: companyCtrl, decoration: const InputDecoration(labelText: 'Company')),
                TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Title')),
                TextField(controller: deptCtrl, decoration: const InputDecoration(labelText: 'Department')),
                TextField(controller: locCtrl, decoration: const InputDecoration(labelText: 'Location')),
                TextField(controller: webCtrl, decoration: const InputDecoration(labelText: 'Website')),
                TextField(controller: phoneCtrl, decoration: const InputDecoration(labelText: 'Phone')),
                TextField(controller: bioCtrl, maxLines: 3, decoration: const InputDecoration(labelText: 'Bio')),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(RecruiterProfile(
              id: current.id,
              fullName: nameCtrl.text.trim(),
              role: current.role,
              companyName: companyCtrl.text.trim(),
              title: titleCtrl.text.trim(),
              department: deptCtrl.text.trim(),
              location: locCtrl.text.trim(),
              website: webCtrl.text.trim(),
              phone: phoneCtrl.text.trim(),
              bio: bioCtrl.text.trim(),
              jobsPosted: current.jobsPosted,
            )),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    for (final c in [nameCtrl, companyCtrl, titleCtrl, deptCtrl, locCtrl, webCtrl, phoneCtrl, bioCtrl]) {
      c.dispose();
    }
    if (saved == null) return;
    try {
      await ref.read(platformExtensionsRepositoryProvider).updateMyRecruiterProfile(saved);
      ref.invalidate(recruiterProfileProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Recruiter profile updated.')),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(recruiterProfileProvider);
    return AppCard(
      padding: const EdgeInsets.all(20),
      child: async.when(
        loading: () => const LinearProgressIndicator(),
        error: (error, _) => Text('Could not load recruiter profile: $error'),
        data: (profile) {
          if (profile == null) return const SizedBox.shrink();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text('Recruiter Profile Details', style: Theme.of(context).textTheme.titleLarge),
                  ),
                  FilledButton.icon(
                    onPressed: () => _edit(context, ref, profile),
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    label: const Text('Edit'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text('Company: ${profile.companyName ?? 'Not set'}'),
              Text('Title: ${profile.title ?? 'Not set'}  •  Department: ${profile.department ?? 'Not set'}'),
              Text('Location: ${profile.location ?? 'Not set'}  •  Jobs posted: ${profile.jobsPosted}'),
              if (profile.website != null && profile.website!.isNotEmpty) Text('Website: ${profile.website}'),
              if (profile.bio != null && profile.bio!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(profile.bio!),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _EndorsementsCard extends ConsumerWidget {
  const _EndorsementsCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(myEndorsementsProvider);
    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Endorsements', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          async.when(
            loading: () => const LinearProgressIndicator(),
            error: (error, _) => Text('Could not load endorsements: $error'),
            data: (items) {
              if (items.isEmpty) {
                return const Text('No endorsements received yet.');
              }
              return Column(
                children: [
                  for (final e in items)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.verified_outlined, color: AppColors.primaryGreen),
                      title: Text('${e.skill} • ${e.authorName}'),
                      subtitle: Text(
                        '${e.relationship == null ? '' : '${e.relationship} — '}${e.comment}',
                      ),
                      trailing: IconButton(
                        tooltip: 'Remove endorsement',
                        icon: const Icon(Icons.delete_outline, color: AppColors.error),
                        onPressed: () async {
                          try {
                            await ref.read(platformExtensionsRepositoryProvider).deleteEndorsement(e.id);
                            ref.invalidate(myEndorsementsProvider);
                          } catch (error) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
                            }
                          }
                        },
                      ),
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
