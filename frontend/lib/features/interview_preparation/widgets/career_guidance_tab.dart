import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../models/career_guidance.dart';
import '../providers/interview_provider.dart';
import 'interview_configuration_panel.dart';

class CareerGuidanceTab extends ConsumerStatefulWidget {
  const CareerGuidanceTab({super.key, required this.padding});

  final EdgeInsets padding;

  @override
  ConsumerState<CareerGuidanceTab> createState() => _CareerGuidanceTabState();
}

class _CareerGuidanceTabState extends ConsumerState<CareerGuidanceTab> {
  final _targetRoleController = TextEditingController();

  @override
  void dispose() {
    _targetRoleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final guidanceAsync = ref.watch(careerGuidanceProvider);
    final settings = ref.watch(interviewSettingsProvider);
    final result = guidanceAsync.asData?.value;
    final canGenerate =
        settings.apiKeyId?.isNotEmpty == true &&
        settings.model.trim().isNotEmpty &&
        !guidanceAsync.isLoading;

    return SingleChildScrollView(
      padding: widget.padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Personalized Career Guidance',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 6),
          Text(
            'Use your saved profile to explore career paths, identify skill gaps, and build a learning roadmap.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          const InterviewConfigurationPanel(showInterviewInputs: false),
          const SizedBox(height: 14),
          TextField(
            controller: _targetRoleController,
            decoration: const InputDecoration(
              labelText: 'Career goal (optional)',
              hintText: 'Leave blank to use your saved profile preferences',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: canGenerate
                ? () => ref
                      .read(careerGuidanceProvider.notifier)
                      .generate(targetRole: _targetRoleController.text)
                : null,
            icon: guidanceAsync.isLoading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.auto_awesome_outlined),
            label: Text(
              guidanceAsync.isLoading
                  ? 'Generating guidance...'
                  : 'Generate Career Guidance',
            ),
          ),
          if (guidanceAsync.hasError) ...[
            const SizedBox(height: 12),
            AppCard(
              child: Text(
                guidanceAsync.error.toString(),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          ],
          const SizedBox(height: 16),
          if (result == null && !guidanceAsync.isLoading)
            const EmptyStateView(
              icon: Icons.route_outlined,
              title: 'Ready to plan your next step?',
              message: 'Choose an AI provider, active key, and model, then generate guidance based on your candidate profile.',
            )
          else if (result != null)
            _GuidanceResult(result: result),
        ],
      ),
    );
  }
}

class _GuidanceResult extends StatelessWidget {
  const _GuidanceResult({required this.result});

  final CareerGuidanceResponse result;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                result.targetRole == null
                    ? 'Career profile'
                    : 'Guidance for ${result.targetRole}',
                style: textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(result.summary),
              const SizedBox(height: 8),
              Text(
                'Generated with ${result.provider} · ${result.model}',
                style: textTheme.bodySmall,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _ResultSection(
          title: 'Recommended career paths',
          children: [
            for (final path in result.careerPaths)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('${path.title} · ${path.fitScore.round()}% fit'),
                subtitle: Text(
                  '${path.description}${path.nextSteps.isEmpty ? '' : '\nNext: ${path.nextSteps.join('; ')}'}',
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        _ResultSection(
          title: 'Skill-gap analysis',
          children: result.skillGaps.isEmpty
              ? [const Text('No priority skill gaps were identified.')]
              : [
                  for (final gap in result.skillGaps)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(gap.skill),
                      subtitle: Text(
                        '${gap.currentLevel} → ${gap.targetLevel}\n${gap.rationale}\n${gap.recommendation}',
                      ),
                    ),
                ],
        ),
        const SizedBox(height: 12),
        _ResultSection(
          title: 'Recommended skills',
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final skill in result.recommendedSkills)
                  Chip(label: Text(skill)),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),
        _ResultSection(
          title: 'Learning roadmap',
          children: [
            for (var index = 0; index < result.learningRoadmap.length; index++)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(child: Text('${index + 1}')),
                title: Text(
                  '${result.learningRoadmap[index].title} · ${result.learningRoadmap[index].duration}',
                ),
                subtitle: Text(
                  '${result.learningRoadmap[index].objective}\n'
                  'Skills: ${result.learningRoadmap[index].skills.join(', ')}\n'
                  '${result.learningRoadmap[index].actions.join('\n')}',
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _ResultSection extends StatelessWidget {
  const _ResultSection({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 6),
          ...children,
        ],
      ),
    );
  }
}
