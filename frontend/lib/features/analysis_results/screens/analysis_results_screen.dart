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
import '../../../core/widgets/animated_ats_gauge.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/section_header.dart';
import '../../../models/job_listing.dart';
import '../../../models/resume_analysis.dart';
import '../../../repositories/repositories_provider.dart';
import '../../authentication/providers/auth_provider.dart';
import '../../job_matching/providers/jobs_provider.dart';
import '../../resume_analysis/providers/analysis_provider.dart';
import '../widgets/skills_chart_card.dart';

/// Module 4: Detailed 4-tab Analysis Results screen (Overview, Skills, Strengths, Areas to Improve).
class AnalysisResultsScreen extends ConsumerWidget {
  const AnalysisResultsScreen({super.key, this.targetJob});

  final JobListing? targetJob;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final padding = Responsive.pagePadding(context);
    final analysisAsync = ref.watch(analysisProvider);
    final targetJob = this.targetJob;

    return analysisAsync.when(
      loading: () => Padding(
        padding: padding,
        child: const LoadingStateView(message: 'Loading analysis results...'),
      ),
      error: (err, _) => Padding(
        padding: padding,
        child: ErrorStateView(
          message: err.toString(),
          onRetry: () => ref.read(analysisProvider.notifier).refreshLatest(),
          onOpenSettings: () => context.go(AppRoutes.settings),
        ),
      ),
      data: (analysis) {
        if (analysis == null) {
          return SingleChildScrollView(
            padding: padding,
            child: EmptyStateView(
              icon: Icons.analytics_outlined,
              title: 'No Analysis Results Yet',
              message: 'Upload and analyze a resume to unlock the full Overview, Skills, Strengths, and Areas to Improve breakdown.',
              actionLabel: 'Go to Resume Analysis',
              onAction: () => context.go(AppRoutes.analysis),
            ),
          );
        }

        return DefaultTabController(
          length: 4,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                color: AppColors.white,
                padding: EdgeInsets.fromLTRB(
                  padding.left,
                  18,
                  padding.right,
                  0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SectionHeader(
                      title: 'Resume Analysis Results',
                      subtitle:
                          '${analysis.resumeFileName} • Analyzed ${Formatters.dateTime(analysis.analyzedAt)}'
                          '${targetJob == null ? '' : '\nWorkflow job: ${targetJob.title} at ${targetJob.companyName} (overall resume score)'}',
                      trailing: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _AnalysisPdfDownloadButton(analysis: analysis),
                          if (targetJob != null)
                            _ApplyForAnalyzedJobButton(
                              job: targetJob,
                              resumeId: analysis.resumeId,
                              analysisId: analysis.id,
                            ),
                          OutlinedButton.icon(
                            onPressed: () {
                              if (targetJob != null) {
                                context.go(
                                  AppRoutes.jobDetails,
                                  extra: targetJob,
                                );
                              } else {
                                context.go(AppRoutes.jobs);
                              }
                            },
                            icon: const Icon(
                              Icons.work_outline_rounded,
                              size: 18,
                            ),
                            label: Text(
                              targetJob == null
                                  ? 'View Recommended Jobs'
                                  : 'Back to Job Details',
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    const TabBar(
                      isScrollable: true,
                      tabAlignment: TabAlignment.start,
                      tabs: [
                        Tab(text: 'Overview'),
                        Tab(text: 'Skills'),
                        Tab(text: 'Strengths'),
                        Tab(text: 'Areas to Improve'),
                      ],
                    ),
                  ],
                ),
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    _OverviewTab(analysis: analysis, padding: padding),
                    _SkillsTab(analysis: analysis, padding: padding),
                    _InsightsTab(
                      items: analysis.strengths,
                      emptyTitle: 'No Strengths Recorded',
                      emptyMessage: 'Strength highlights from your AI analysis will appear here.',
                      icon: Icons.verified_outlined,
                      accentColor: AppColors.primaryGreen,
                      padding: padding,
                    ),
                    _AreasToImproveTab(analysis: analysis, padding: padding),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _AnalysisPdfDownloadButton extends ConsumerStatefulWidget {
  const _AnalysisPdfDownloadButton({required this.analysis});

  final ResumeAnalysis analysis;

  @override
  ConsumerState<_AnalysisPdfDownloadButton> createState() =>
      _AnalysisPdfDownloadButtonState();
}

class _AnalysisPdfDownloadButtonState
    extends ConsumerState<_AnalysisPdfDownloadButton> {
  bool _isDownloading = false;

  Future<void> _download() async {
    final accessToken = ref.read(authProvider).value?.token?.trim();
    if (accessToken == null || accessToken.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Authentication required. Please sign in.'),
        ),
      );
      return;
    }

    setState(() => _isDownloading = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final bytes = await ref
          .read(analysisRepositoryProvider)
          .downloadAnalysisPdf(widget.analysis.id, accessToken: accessToken);
      if (!mounted) return;
      await FilePicker.saveFile(
        fileName: 'AI-Resume-Analysis-${widget.analysis.id}.pdf',
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
        bytes: bytes,
      );
    } on ApiException catch (error) {
      if (mounted) {
        messenger.showSnackBar(SnackBar(content: Text(error.message)));
      }
    } on PlatformException catch (error) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              error.message ?? 'Unable to save the analysis report.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isDownloading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: _isDownloading ? null : _download,
      icon: _isDownloading
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.picture_as_pdf_outlined, size: 18),
      label: Text(_isDownloading ? 'Downloading...' : 'Download PDF'),
    );
  }
}

class _ApplyForAnalyzedJobButton extends ConsumerStatefulWidget {
  const _ApplyForAnalyzedJobButton({required this.job, required this.resumeId, required this.analysisId});

  final JobListing job;
  final String resumeId;
  final String analysisId;

  @override
  ConsumerState<_ApplyForAnalyzedJobButton> createState() =>
      _ApplyForAnalyzedJobButtonState();
}

class _ApplyForAnalyzedJobButtonState
    extends ConsumerState<_ApplyForAnalyzedJobButton> {
  bool _isApplying = false;

  Future<void> _apply() async {
    setState(() => _isApplying = true);
    final error = await ref
        .read(matchingJobsProvider.notifier)
        .apply(widget.job.id, resumeId: widget.resumeId, analysisId: widget.analysisId);
    if (!mounted) return;
    setState(() => _isApplying = false);
    if (error != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Application submitted for ${widget.job.title}.')),
    );
    context.go(AppRoutes.jobs);
  }

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: _isApplying || widget.job.isApplied ? null : _apply,
      icon: _isApplying
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.white,
              ),
            )
          : Icon(
              widget.job.isApplied ? Icons.check_rounded : Icons.send_rounded,
              size: 18,
            ),
      label: Text(
        widget.job.isApplied
            ? 'Applied'
            : _isApplying
            ? 'Applying...'
            : 'Apply Now',
      ),
    );
  }
}

class _OverviewTab extends StatelessWidget {
  const _OverviewTab({required this.analysis, required this.padding});

  final ResumeAnalysis analysis;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final twoCol = constraints.maxWidth >= 820;
              final scoreCard = AppCard(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Text(
                      'Overall ATS Score',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 16),
                    AnimatedAtsGauge(percentage: analysis.overallAtsScore),
                  ],
                ),
              );

              final summaryCard = AppCard(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Core Assessment Scores',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 16),
                    _ScoreLine(
                      label: 'Technical Skills Assessment',
                      score: analysis.technicalSkillsScore,
                    ),
                    const SizedBox(height: 14),
                    _ScoreLine(
                      label: 'Experience Compatibility',
                      score: analysis.experienceMatchScore,
                    ),
                    const SizedBox(height: 14),
                    _ScoreLine(
                      label: 'ATS Formatting',
                      score: analysis.formattingScore,
                    ),
                    const SizedBox(height: 14),
                    _ScoreLine(
                      label: 'Keyword Density',
                      score: analysis.keywordDensityScore,
                    ),
                  ],
                ),
              );

              if (!analysis.hasScoreBreakdown) {
                return Column(
                  children: [
                    scoreCard,
                    if (analysis.scoreExplanation.isNotEmpty ||
                        analysis.summary.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Analysis Summary',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            if (analysis.scoreExplanation.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(
                                analysis.scoreExplanation,
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ],
                            if (analysis.summary.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(
                                analysis.summary,
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ],
                );
              }

              if (!twoCol) {
                return Column(
                  children: [
                    scoreCard,
                    const SizedBox(height: 16),
                    summaryCard,
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 4, child: scoreCard),
                  const SizedBox(width: 20),
                  Expanded(flex: 6, child: summaryCard),
                ],
              );
            },
          ),
          const SizedBox(height: 20),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Missing Keywords (${analysis.missingKeywords.length})',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                if (analysis.missingKeywords.isEmpty)
                  Text(
                    'No missing keywords flagged.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  )
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final kw in analysis.missingKeywords)
                        Chip(
                          backgroundColor: AppColors.warningSurface,
                          labelStyle: const TextStyle(
                            color: AppColors.warning,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                          label: Text(kw),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SkillsTab extends StatelessWidget {
  const _SkillsTab({required this.analysis, required this.padding});

  final ResumeAnalysis analysis;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SkillsChartCard(skills: analysis.matchedSkills),
          const SizedBox(height: 20),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Assessed Skills Breakdown',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 14),
                if (analysis.matchedSkills.isEmpty)
                  Text(
                    'No skills detected for this analysis.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  )
                else
                  for (final s in analysis.matchedSkills) ...[
                    _ScoreLine(
                      label: '${s.name} (${s.category})',
                      score: s.proficiencyScore,
                    ),
                    const SizedBox(height: 12),
                  ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InsightsTab extends StatelessWidget {
  const _InsightsTab({
    required this.items,
    required this.emptyTitle,
    required this.emptyMessage,
    required this.icon,
    required this.accentColor,
    required this.padding,
  });

  final List<AnalysisInsight> items;
  final String emptyTitle;
  final String emptyMessage;
  final IconData icon;
  final Color accentColor;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return SingleChildScrollView(
        padding: padding,
        child: EmptyStateView(
          icon: icon,
          title: emptyTitle,
          message: emptyMessage,
        ),
      );
    }

    return SingleChildScrollView(
      padding: padding,
      child: Column(
        children: [
          for (final item in items) ...[
            AppCard(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppColors.lightGreen,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, color: accentColor),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                item.title,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                            StatusBadge(label: '${item.impact} Impact'),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          item.description,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

class _AreasToImproveTab extends StatelessWidget {
  const _AreasToImproveTab({required this.analysis, required this.padding});

  final ResumeAnalysis analysis;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (analysis.areasToImprove.isEmpty &&
              analysis.optimizationSuggestions.isEmpty)
            const EmptyStateView(
              icon: Icons.tips_and_updates_outlined,
              title: 'No Improvement Items Listed',
              message: 'Improvement recommendations and optimization tips will display here after analysis.',
            )
          else ...[
            for (final item in analysis.areasToImprove) ...[
              AppCard(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: AppColors.warningSurface,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.build_outlined,
                        color: AppColors.warning,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  item.title,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium,
                                ),
                              ),
                              StatusBadge(
                                label: item.impact,
                                color: AppColors.warning,
                                backgroundColor: AppColors.warningSurface,
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            item.description,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (analysis.optimizationSuggestions.isNotEmpty) ...[
              const SizedBox(height: 8),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Resume Optimization Suggestions',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 12),
                    for (final tip in analysis.optimizationSuggestions)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.check_circle_outline_rounded,
                              color: AppColors.primaryGreen,
                              size: 19,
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
          ],
        ],
      ),
    );
  }
}

class _ScoreLine extends StatelessWidget {
  const _ScoreLine({required this.label, required this.score});

  final String label;
  final double score;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: Theme.of(context).textTheme.titleSmall),
            Text(
              '${score.round()}%',
              style: Theme.of(context).textTheme.titleSmall
                  ?.copyWith(color: AppColors.darkGreen),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: (score / 100).clamp(0.0, 1.0),
            minHeight: 8,
            backgroundColor: AppColors.lightGreen,
            color: AppColors.primaryGreen,
          ),
        ),
      ],
    );
  }
}
