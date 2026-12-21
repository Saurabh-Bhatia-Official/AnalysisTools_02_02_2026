import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/section_header.dart';
import '../providers/interview_provider.dart';
import 'interview_configuration_panel.dart';

/// Interactive Mock Interview workspace with live practice timer and AI answer evaluation.
class MockInterviewTab extends ConsumerStatefulWidget {
  const MockInterviewTab({
    super.key,
    required this.padding,
    this.initialPrompt,
  });

  final EdgeInsets padding;
  final String? initialPrompt;

  @override
  ConsumerState<MockInterviewTab> createState() => _MockInterviewTabState();
}

class _MockInterviewTabState extends ConsumerState<MockInterviewTab> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _questionController;
  final TextEditingController _roleController = TextEditingController();
  final TextEditingController _answerController = TextEditingController();

  Timer? _timer;
  int _elapsedSeconds = 0;
  bool _timerRunning = false;

  @override
  void initState() {
    super.initState();
    _questionController = TextEditingController(
      text: widget.initialPrompt ?? '',
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(ref.read(mockInterviewProvider.notifier).loadHistory());
      }
    });
  }

  @override
  void didUpdateWidget(covariant MockInterviewTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialPrompt != null &&
        widget.initialPrompt!.isNotEmpty &&
        widget.initialPrompt != oldWidget.initialPrompt) {
      _questionController.text = widget.initialPrompt!;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _questionController.dispose();
    _roleController.dispose();
    _answerController.dispose();
    super.dispose();
  }

  void _toggleTimer() {
    if (_timerRunning) {
      _timer?.cancel();
      setState(() => _timerRunning = false);
    } else {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) {
          setState(() => _elapsedSeconds++);
        }
      });
      setState(() => _timerRunning = true);
    }
  }

  void _resetTimer() {
    _timer?.cancel();
    setState(() {
      _timerRunning = false;
      _elapsedSeconds = 0;
    });
  }

  String _formatDuration(int totalSeconds) {
    final m = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _submitAnswer() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final ok = await ref
        .read(mockInterviewProvider.notifier)
        .submitAnswer(
          questionPrompt: _questionController.text,
          userAnswer: _answerController.text,
          targetRole: _roleController.text,
        );
    if (ok && mounted) {
      _timer?.cancel();
      setState(() => _timerRunning = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Mock interview response evaluated.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final mockState = ref.watch(mockInterviewProvider);
    final settings = ref.watch(interviewSettingsProvider);
    final canEvaluate =
        (settings.apiKeyId?.isNotEmpty ?? false) &&
        settings.model.trim().isNotEmpty;
    final wordCount = _answerController.text
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .length;

    return SingleChildScrollView(
      padding: widget.padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const InterviewConfigurationPanel(),
          const SizedBox(height: 16),
          AppCard(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Mock Interview Practice Session',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.lightGreen,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.timer_outlined,
                              size: 16,
                              color: AppColors.darkGreen,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _formatDuration(_elapsedSeconds),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppColors.darkGreen,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        tooltip: _timerRunning ? 'Pause timer' : 'Start timer',
                        onPressed: _toggleTimer,
                        icon: Icon(
                          _timerRunning
                              ? Icons.pause_circle_outline_rounded
                              : Icons.play_circle_outline_rounded,
                          color: AppColors.primaryGreen,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Reset timer',
                        onPressed: _resetTimer,
                        icon: const Icon(Icons.replay_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _roleController,
                    decoration: const InputDecoration(
                      labelText: 'Target Role (Optional)',
                      hintText: 'e.g. Senior Backend Engineer',
                      prefixIcon: Icon(Icons.badge_outlined),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _questionController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Interview Question Prompt',
                      hintText: 'Enter an interview question or pick one from Questions tab',
                      prefixIcon: Icon(Icons.help_outline_rounded),
                    ),
                    validator: (value) {
                      if ((value?.trim() ?? '').isEmpty) {
                        return 'Please enter an interview question prompt';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _answerController,
                    maxLines: 6,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Your Structured Response (STAR Method)',
                      hintText: 'Describe the Situation, Task, Action, and measurable Result...',
                      alignLabelWithHint: true,
                    ),
                    validator: (value) {
                      if ((value?.trim() ?? '').length < 20) {
                        return 'Please write at least 20 characters for meaningful feedback';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '$wordCount words • ${_answerController.text.length} characters',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (!canEvaluate) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Select an active AI key and model in AI Interview Setup to evaluate answers.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                  if (mockState.error != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.errorSurface,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        mockState.error!,
                        style: const TextStyle(
                          color: AppColors.error,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton(
                        onPressed: mockState.isEvaluating
                            ? null
                            : () {
                                _answerController.clear();
                                _resetTimer();
                                setState(() {});
                              },
                        child: const Text('Clear Response'),
                      ),
                      const SizedBox(width: 12),
                      FilledButton.icon(
                        onPressed: mockState.isEvaluating || !canEvaluate
                            ? null
                            : _submitAnswer,
                        icon: mockState.isEvaluating
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.white,
                                ),
                              )
                            : const Icon(Icons.auto_awesome_rounded, size: 18),
                        label: const Text('Evaluate Answer with AI'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Session Evaluation History',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              if (mockState.isLoadingHistory)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                IconButton(
                  tooltip: 'Refresh history',
                  onPressed: () => ref
                      .read(mockInterviewProvider.notifier)
                      .loadHistory(force: true),
                  icon: const Icon(Icons.refresh_rounded),
                ),
            ],
          ),
          if (mockState.historyError != null) ...[
            const SizedBox(height: 8),
            AppCard(
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      mockState.historyError!,
                      style: const TextStyle(color: AppColors.error),
                    ),
                  ),
                  TextButton(
                    onPressed: () => ref
                        .read(mockInterviewProvider.notifier)
                        .loadHistory(force: true),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          ] else if (!mockState.isLoadingHistory &&
              mockState.history.isEmpty) ...[
            const SizedBox(height: 8),
            const Text('No interview evaluations yet.'),
          ],
          if (mockState.history.isNotEmpty) ...[
            const SizedBox(height: 12),
            for (final item in mockState.history) ...[
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.questionPrompt,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        StatusBadge(
                          label: 'Clarity ${item.clarityScore.round()}%',
                        ),
                        const SizedBox(width: 6),
                        StatusBadge(
                          label: 'Relevance ${item.relevanceScore.round()}%',
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      Formatters.dateTime(item.submittedAt),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Your Answer',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 4),
                    Text(item.userAnswer),
                    const SizedBox(height: 10),
                    Text(
                      'AI Feedback',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.feedback,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    if (item.suggestions.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      for (final tip in item.suggestions)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.arrow_right_rounded,
                                color: AppColors.primaryGreen,
                              ),
                              Expanded(child: Text(tip)),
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
        ],
      ),
    );
  }
}
