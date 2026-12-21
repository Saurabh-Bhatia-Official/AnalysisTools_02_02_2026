import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/animated_ats_gauge.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/section_header.dart';
import '../../../models/job_listing.dart';
import '../../../models/resume_analysis.dart';
import '../../resume_upload/providers/resume_provider.dart';
import '../providers/analysis_provider.dart';

/// Module 3: AI Resume Analysis dashboard with ATS gauge, skills, experience match, and recommendations.
class ResumeAnalysisScreen extends ConsumerStatefulWidget {
  const ResumeAnalysisScreen({super.key, this.targetJob});

  final JobListing? targetJob;

  @override
  ConsumerState<ResumeAnalysisScreen> createState() =>
      _ResumeAnalysisScreenState();
}

class _ResumeAnalysisScreenState extends ConsumerState<ResumeAnalysisScreen> {
  String? _selectedResumeId;

  @override
  Widget build(BuildContext context) {
    final padding = Responsive.pagePadding(context);
    final resumes = ref.watch(resumesProvider).value ?? const [];
    final analysisAsync = ref.watch(analysisProvider);
    final targetJob = widget.targetJob;

    final effectiveResumeId =
        _selectedResumeId ?? (resumes.isNotEmpty ? resumes.first.id : null);

    return SingleChildScrollView(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: targetJob == null
                ? 'AI Resume Analysis'
                : 'Optional Resume Analysis',
            subtitle: 'Review your resume before applying. You can apply directly without running an analysis.',
            trailing: Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                if (analysisAsync.value != null)
                  OutlinedButton.icon(
                    onPressed: () =>
                        context.go(AppRoutes.analysisResults, extra: targetJob),
                    icon: const Icon(Icons.tab_rounded, size: 18),
                    label: const Text('Detailed 4-Tab Report'),
                  ),
                FilledButton.icon(
                  onPressed:
                      effectiveResumeId == null || analysisAsync.isLoading
                      ? null
                      : () => ref
                            .read(analysisProvider.notifier)
                            .analyzeResume(effectiveResumeId),
                  icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                  label: const Text('Run AI Analysis'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          if (targetJob != null) ...[
            AppCard(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  const Icon(
                    Icons.work_outline_rounded,
                    color: AppColors.primaryGreen,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Selected job',
                          style: Theme.of(context).textTheme.labelMedium,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${targetJob.title} at ${targetJob.companyName}',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'The available analyzer reviews your resume overall; it does not calculate a score specific to this job.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
          ],

          if (resumes.isNotEmpty)
            AppCard(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const Icon(
                    Icons.description_outlined,
                    color: AppColors.primaryGreen,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: effectiveResumeId,
                      decoration: const InputDecoration(
                        labelText: 'Target Resume for Analysis',
                        isDense: true,
                      ),
                      items: [
                        for (final r in resumes)
                          DropdownMenuItem(
                            value: r.id,
                            child: Text(
                              '${r.fileName} (${Formatters.fileSize(r.fileSizeBytes)})',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (val) =>
                          setState(() => _selectedResumeId = val),
                    ),
                  ),
                ],
              ),
            ),

          const SizedBox(height: 18),

          analysisAsync.when(
            loading: () => const _AnalysisProgressCard(),
            error: (err, _) => ErrorStateView(
              title: 'Resume Analysis Failed',
              message: err.toString(),
              onRetry: () {
                if (effectiveResumeId != null) {
                  ref
                      .read(analysisProvider.notifier)
                      .analyzeResume(effectiveResumeId);
                } else {
                  ref.read(analysisProvider.notifier).refreshLatest();
                }
              },
              onOpenSettings: () => context.go(AppRoutes.settings),
            ),
            data: (analysis) {
              if (analysis == null) {
                return EmptyStateView(
                  icon: Icons.auto_awesome_outlined,
                  title: 'No Resume Analysis Available',
                  message: resumes.isEmpty
                      ? 'Upload a resume document first, then run AI Resume Analysis to view your real ATS compatibility score and insights.'
                      : 'Select an uploaded resume above and click "Run AI Analysis" to evaluate it.',
                  actionLabel: resumes.isEmpty ? 'Upload Resume' : null,
                  onAction: resumes.isEmpty
                      ? () => context.go(AppRoutes.uploadResume)
                      : null,
                );
              }
              return _AnalysisOverviewContent(
                analysis: analysis,
                targetJob: targetJob,
              );
            },
          ),
        ],
      ),
    );
  }
}

class _AnalysisProgressCard extends StatelessWidget {
  const _AnalysisProgressCard();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(28),
      child: Column(
        children: [
          const SizedBox(
            width: 56,
            height: 56,
            child: CircularProgressIndicator(
              strokeWidth: 5,
              color: AppColors.primaryGreen,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Analyzing Resume with AI...',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 6),
          Text(
            'Evaluating ATS formatting, technical skills, keyword alignment, and experience match.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 18),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: const LinearProgressIndicator(
              minHeight: 8,
              backgroundColor: AppColors.lightGreen,
              color: AppColors.primaryGreen,
            ),
          ),
        ],
      ),
    );
  }
}

class _AnalysisOverviewContent extends StatelessWidget {
  const _AnalysisOverviewContent({
    required this.analysis,
    required this.targetJob,
  });

  final ResumeAnalysis analysis;
  final JobListing? targetJob;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Top ATS & Core Metrics
        LayoutBuilder(
          builder: (context, constraints) {
            final twoCol = constraints.maxWidth >= 860;
            final atsCard = AppCard(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Text(
                    'ATS Compatibility Score',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    analysis.resumeFileName,
                    style: Theme.of(context).textTheme.bodySmall,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 20),
                  AnimatedAtsGauge(
                    percentage: analysis.overallAtsScore,
                    size: 170,
                    strokeWidth: 15,
                  ),
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    onPressed: () =>
                        context.go(AppRoutes.analysisResults, extra: targetJob),
                    icon: const Icon(Icons.analytics_outlined, size: 18),
                    label: const Text('Open Full Analysis Tabs'),
                  ),
                ],
              ),
            );

            final breakdownCard = AppCard(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Compatibility Breakdown',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  _ProgressMetricRow(
                    label: 'Technical Skills Alignment',
                    value: analysis.technicalSkillsScore,
                    icon: Icons.code_rounded,
                  ),
                  const SizedBox(height: 14),
                  _ProgressMetricRow(
                    label: 'Experience Matching',
                    value: analysis.experienceMatchScore,
                    icon: Icons.work_history_outlined,
                  ),
                  const SizedBox(height: 14),
                  _ProgressMetricRow(
                    label: 'ATS Formatting & Structure',
                    value: analysis.formattingScore,
                    icon: Icons.article_outlined,
                  ),
                  const SizedBox(height: 14),
                  _ProgressMetricRow(
                    label: 'Keyword Density',
                    value: analysis.keywordDensityScore,
                    icon: Icons.key_outlined,
                  ),
                ],
              ),
            );

            if (!twoCol) {
              return Column(
                children: [atsCard, const SizedBox(height: 16), breakdownCard],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 4, child: atsCard),
                const SizedBox(width: 20),
                Expanded(flex: 6, child: breakdownCard),
              ],
            );
          },
        ),
        const SizedBox(height: 20),

        // Skills & Recommended Roles
        LayoutBuilder(
          builder: (context, constraints) {
            final twoCol = constraints.maxWidth >= 860;

            final skillsCard = AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Skills Analysis (${analysis.matchedSkills.length})',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  if (analysis.matchedSkills.isEmpty)
                    Text(
                      'No skill assessments returned for this resume.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    )
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final s in analysis.matchedSkills)
                          Chip(
                            label: Text(
                              '${s.name} • ${s.proficiencyScore.round()}%',
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            );

            final rolesCard = AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Recommended Roles',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      TextButton(
                        onPressed: () => context.go(AppRoutes.jobs),
                        child: const Text('Find Jobs'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (analysis.recommendedRoles.isEmpty)
                    Text(
                      'No role recommendations returned yet.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    )
                  else
                    for (final role in analysis.recommendedRoles)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.check_circle_outline_rounded,
                              size: 18,
                              color: AppColors.primaryGreen,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                role,
                                style: Theme.of(context).textTheme.bodyLarge,
                              ),
                            ),
                          ],
                        ),
                      ),
                ],
              ),
            );

            if (!twoCol) {
              return Column(
                children: [skillsCard, const SizedBox(height: 16), rolesCard],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: skillsCard),
                const SizedBox(width: 20),
                Expanded(child: rolesCard),
              ],
            );
          },
        ),
        const SizedBox(height: 20),

        // Improvement Suggestions
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Resume Improvement Suggestions',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              if (analysis.optimizationSuggestions.isEmpty)
                Text(
                  'No additional optimization suggestions returned.',
                  style: Theme.of(context).textTheme.bodyMedium,
                )
              else
                for (final tip in analysis.optimizationSuggestions)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.lightbulb_outline_rounded,
                          color: AppColors.warning,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            tip,
                            style: Theme.of(context).textTheme.bodyLarge,
                          ),
                        ),
                      ],
                    ),
                  ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ProgressMetricRow extends StatelessWidget {
  const _ProgressMetricRow({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final double value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final normalized = (value / 100).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 17, color: AppColors.primaryGreen),
            const SizedBox(width: 8),
            Expanded(
              child: Text(label, style: Theme.of(context).textTheme.titleSmall),
            ),
            Text(
              '${value.round()}%',
              style: Theme.of(context).textTheme.titleSmall
                  ?.copyWith(color: AppColors.darkGreen),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: normalized,
            minHeight: 8,
            backgroundColor: AppColors.lightGreen,
            color: AppColors.primaryGreen,
          ),
        ),
      ],
    );
  }
}
