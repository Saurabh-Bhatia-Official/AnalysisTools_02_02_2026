import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/section_header.dart';
import '../../../models/interview_question.dart';
import '../providers/interview_provider.dart';
import 'interview_configuration_panel.dart';

/// Question Bank tab covering Top, Technical, HR, and Role-Based interview questions.
class QuestionsTab extends ConsumerWidget {
  const QuestionsTab({
    super.key,
    required this.padding,
    required this.onPracticeQuestion,
  });

  final EdgeInsets padding;
  final ValueChanged<String> onPracticeQuestion;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedCategory = ref.watch(selectedQuestionCategoryProvider);
    final questionsAsync = ref.watch(interviewQuestionsProvider);
    final settings = ref.watch(interviewSettingsProvider);
    final canGenerate =
        (settings.apiKeyId?.isNotEmpty ?? false) &&
        settings.model.trim().isNotEmpty &&
        (settings.resumeId?.isNotEmpty ?? false) &&
        (settings.jobId?.isNotEmpty ?? false);

    return SingleChildScrollView(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const InterviewConfigurationPanel(),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final cat in InterviewQuestionCategory.values)
                ChoiceChip(
                  label: Text(cat.label),
                  selected: selectedCategory == cat,
                  selectedColor: AppColors.primaryGreen,
                  labelStyle: TextStyle(
                    color: selectedCategory == cat
                        ? AppColors.white
                        : AppColors.darkGreen,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (_) => ref
                      .read(selectedQuestionCategoryProvider.notifier)
                      .select(cat),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              onPressed: !canGenerate || questionsAsync.isLoading
                  ? null
                  : () => ref
                        .read(interviewQuestionsProvider.notifier)
                        .generate(),
              icon: questionsAsync.isLoading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.white,
                      ),
                    )
                  : const Icon(Icons.auto_awesome_rounded, size: 18),
              label: Text(
                questionsAsync.isLoading
                    ? 'Generating...'
                    : 'Generate interview questions',
              ),
            ),
          ),
          const SizedBox(height: 18),
          questionsAsync.when(
            loading: () => const LoadingStateView(
              message: 'Generating interview questions with AI...',
            ),
            error: (err, _) => ErrorStateView(
              message: err.toString(),
              onRetry: () =>
                  ref.read(interviewQuestionsProvider.notifier).generate(),
            ),
            data: (questions) {
              if (questions.isEmpty) {
                return Column(
                  children: [
                    EmptyStateView(
                      icon: Icons.quiz_outlined,
                      title: 'No ${selectedCategory.label} Generated',
                      message: canGenerate
                          ? 'Generate questions using the selected resume, job, and AI configuration.'
                          : 'Select an active AI key and model, a resume, and a published job in AI Interview Setup.',
                      actionLabel: canGenerate
                          ? 'Generate questions'
                          : 'Practice Custom Question',
                      onAction: canGenerate
                          ? () => ref
                                .read(interviewQuestionsProvider.notifier)
                                .generate()
                          : () => onPracticeQuestion(''),
                    ),
                    if (canGenerate) ...[
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: () => onPracticeQuestion(''),
                        child: const Text('Practice a custom question'),
                      ),
                    ],
                  ],
                );
              }

              return Column(
                children: [
                  for (final q in questions) ...[
                    AppCard(
                      padding: const EdgeInsets.all(18),
                      child: ExpansionTile(
                        tilePadding: EdgeInsets.zero,
                        childrenPadding: const EdgeInsets.only(top: 10),
                        shape: const Border(),
                        title: Row(
                          children: [
                            Expanded(
                              child: Text(
                                q.question,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                            const SizedBox(width: 8),
                            StatusBadge(label: q.difficulty),
                          ],
                        ),
                        subtitle: q.role != null
                            ? Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  '${q.category.label} • ${q.role}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              )
                            : null,
                        children: [
                          if (q.keyPoints.isNotEmpty) ...[
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                'Key Points to Cover',
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                            ),
                            const SizedBox(height: 6),
                            for (final point in q.keyPoints)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 4),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Icon(
                                      Icons.check_circle_outline_rounded,
                                      size: 16,
                                      color: AppColors.primaryGreen,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(child: Text(point)),
                                  ],
                                ),
                              ),
                          ],
                          if (q.sampleApproach != null &&
                              q.sampleApproach!.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                'Recommended Approach',
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              q.sampleApproach!,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ],
                          const SizedBox(height: 12),
                          Align(
                            alignment: Alignment.centerRight,
                            child: FilledButton.icon(
                              onPressed: () => onPracticeQuestion(q.question),
                              icon: const Icon(
                                Icons.mic_none_rounded,
                                size: 18,
                              ),
                              label: const Text('Practice in Mock Interview'),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
