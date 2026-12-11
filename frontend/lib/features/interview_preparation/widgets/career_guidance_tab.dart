import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/section_header.dart';
import '../providers/interview_provider.dart';

/// Career Guidance articles and actionable roadmaps fetched from the backend API.
class CareerGuidanceTab extends ConsumerWidget {
  const CareerGuidanceTab({super.key, required this.padding});

  final EdgeInsets padding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final guidanceAsync = ref.watch(careerGuidanceProvider);

    return SingleChildScrollView(
      padding: padding,
      child: guidanceAsync.when(
        loading: () => const LoadingStateView(
          message: 'Loading career guidance articles...',
        ),
        error: (err, _) => ErrorStateView(
          message: err.toString(),
          onRetry: () => ref.invalidate(careerGuidanceProvider),
        ),
        data: (articles) {
          if (articles.isEmpty) {
            return const EmptyStateView(
              icon: Icons.explore_outlined,
              title: 'No Career Guidance Articles Loaded',
              message:
                  'Career roadmaps, negotiation tips, and role transition guides will appear here once connected to the Career Portal API.',
            );
          }

          return Column(
            children: [
              for (final article in articles) ...[
                AppCard(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          StatusBadge(label: article.category),
                          const Spacer(),
                          Text(
                            '${article.readTimeMinutes} min read',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        article.title,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        article.summary,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      if (article.actionSteps.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        for (final step in article.actionSteps)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.check_circle_outline_rounded,
                                  size: 17,
                                  color: AppColors.primaryGreen,
                                ),
                                const SizedBox(width: 8),
                                Expanded(child: Text(step)),
                              ],
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ],
          );
        },
      ),
    );
  }
}
