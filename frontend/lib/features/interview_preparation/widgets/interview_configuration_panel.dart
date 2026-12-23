import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../models/ai_provider_key.dart';
import '../../../models/interview_question.dart';
import '../../../models/job_listing.dart';
import '../../../models/resume_document.dart';
import '../../resume_analysis/providers/analysis_provider.dart';
import '../../resume_upload/providers/resume_provider.dart';
import '../providers/interview_provider.dart';

class InterviewConfigurationPanel extends ConsumerWidget {
  const InterviewConfigurationPanel({
    super.key,
    this.showInterviewInputs = true,
  });

  final bool showInterviewInputs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(interviewSettingsProvider);
    final keysAsync = ref.watch(aiProviderKeysProvider);
    final resumesAsync = showInterviewInputs
        ? ref.watch(resumesProvider)
        : null;
    final jobsAsync = showInterviewInputs
        ? ref.watch(interviewJobsProvider)
        : null;
    final notifier = ref.read(interviewSettingsProvider.notifier);

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              showInterviewInputs ? 'AI Interview Setup' : 'AI Provider Setup',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 10),
            LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth < 240
                    ? constraints.maxWidth
                    : 240.0;
                Widget field(String label, Widget child) => SizedBox(
                  width: width,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                      const SizedBox(height: 5),
                      child,
                    ],
                  ),
                );

                return Wrap(
                  spacing: 12,
                  runSpacing: 10,
                  children: [
                    field(
                      'AI provider',
                      DropdownButtonFormField<String>(
                        initialValue: settings.provider.apiValue,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        items: AIProvider.values
                            .map(
                              (provider) => DropdownMenuItem(
                                value: provider.apiValue,
                                child: Text(provider.displayName),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) {
                            notifier.selectProvider(
                              AIProvider.fromApiValue(value),
                            );
                          }
                        },
                      ),
                    ),
                    field(
                      'Active provider key',
                      keysAsync.when(
                        loading: () => const LinearProgressIndicator(),
                        error: (error, _) => Text(
                          'Could not load API keys: $error',
                          style: const TextStyle(color: AppColors.error),
                        ),
                        data: (keys) {
                          final providerKeys = keys
                              .where(
                                (key) =>
                                    key.active &&
                                    key.provider == settings.provider &&
                                    key.id.isNotEmpty,
                              )
                              .toList();
                          final selectedId =
                              providerKeys.any(
                                (key) => key.id == settings.apiKeyId,
                              )
                              ? settings.apiKeyId
                              : null;
                          return DropdownButtonFormField<String>(
                            initialValue: selectedId,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                            hint: const Text('Select an active key'),
                            items: providerKeys
                                .map(
                                  (key) => DropdownMenuItem(
                                    value: key.id,
                                    child: Text(
                                      '${key.keyName} (${key.maskedKey})',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: notifier.selectApiKey,
                          );
                        },
                      ),
                    ),
                    field(
                      'Model',
                      TextFormField(
                        key: ValueKey(settings.provider),
                        initialValue: settings.model,
                        decoration: InputDecoration(
                          hintText: switch (settings.provider) {
                            AIProvider.gemini => 'e.g. gemini-2.5-flash',
                            AIProvider.openAI => 'e.g. gpt-4o-mini',
                            AIProvider.claude => 'e.g. claude-3-5-sonnet',
                            AIProvider.llama => 'e.g. llama-3.3-70b-versatile',
                            AIProvider.ollama => 'e.g. llama3.2',
                          },
                          border: const OutlineInputBorder(),
                          isDense: true,
                        ),
                        onChanged: notifier.setModel,
                      ),
                    ),
                    if (showInterviewInputs)
                      field(
                        'Resume',
                        resumesAsync!.when(
                          loading: () => const LinearProgressIndicator(),
                          error: (error, _) => Text(
                            'Could not load resumes: $error',
                            style: const TextStyle(color: AppColors.error),
                          ),
                          data: (resumes) => _resumeDropdown(
                            resumes,
                            settings.resumeId,
                            notifier.selectResume,
                          ),
                        ),
                      ),
                    if (showInterviewInputs)
                      field(
                        'Published job',
                        jobsAsync!.when(
                          loading: () => const LinearProgressIndicator(),
                          error: (error, _) => Text(
                            'Could not load jobs: $error',
                            style: const TextStyle(color: AppColors.error),
                          ),
                          data: (jobs) => _jobDropdown(
                            jobs,
                            settings.jobId,
                            notifier.selectJob,
                          ),
                        ),
                      ),
                    if (showInterviewInputs)
                      field(
                        'Interview type',
                        DropdownButtonFormField<String>(
                          initialValue: settings.interviewType,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'TECHNICAL',
                              child: Text('Technical'),
                            ),
                            DropdownMenuItem(value: 'HR', child: Text('HR')),
                            DropdownMenuItem(
                              value: 'MIXED',
                              child: Text('Technical & HR'),
                            ),
                          ],
                          onChanged: (value) {
                            if (value != null) {
                              final category = switch (value) {
                                'TECHNICAL' =>
                                  InterviewQuestionCategory.technical,
                                'HR' => InterviewQuestionCategory.hr,
                                _ => InterviewQuestionCategory.top,
                              };
                              ref
                                  .read(
                                    selectedQuestionCategoryProvider.notifier,
                                  )
                                  .select(category);
                            }
                          },
                        ),
                      ),
                    if (showInterviewInputs)
                      field(
                        'Question count',
                        DropdownButtonFormField<int>(
                          initialValue: settings.numberOfQuestions,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                          items: const [5, 10, 15, 20]
                              .map(
                                (count) => DropdownMenuItem(
                                  value: count,
                                  child: Text('$count questions'),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            if (value != null) {
                              notifier.setNumberOfQuestions(value);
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
      ),
    );
  }

  Widget _resumeDropdown(
    List<ResumeDocument> resumes,
    String? selectedId,
    ValueChanged<String?> onChanged,
  ) {
    final selectableResumes = resumes.where((resume) => resume.id.isNotEmpty);
    return DropdownButtonFormField<String>(
      initialValue: selectableResumes.any((resume) => resume.id == selectedId)
          ? selectedId
          : null,
      isExpanded: true,
      decoration: const InputDecoration(
        border: OutlineInputBorder(),
        isDense: true,
      ),
      hint: const Text('Select a resume'),
      items: selectableResumes
          .map(
            (resume) => DropdownMenuItem(
              value: resume.id,
              child: Text(resume.fileName, overflow: TextOverflow.ellipsis),
            ),
          )
          .toList(),
      onChanged: onChanged,
    );
  }

  Widget _jobDropdown(
    List<JobListing> jobs,
    String? selectedId,
    ValueChanged<String?> onChanged,
  ) {
    final selectableJobs = jobs.where((job) => job.id.isNotEmpty);
    return DropdownButtonFormField<String>(
      initialValue: selectableJobs.any((job) => job.id == selectedId)
          ? selectedId
          : null,
      isExpanded: true,
      decoration: const InputDecoration(
        border: OutlineInputBorder(),
        isDense: true,
      ),
      hint: const Text('Select a published job'),
      items: selectableJobs
          .map(
            (job) => DropdownMenuItem(
              value: job.id,
              child: Text(
                '${job.title} — ${job.companyName}',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          )
          .toList(),
      onChanged: onChanged,
    );
  }
}
