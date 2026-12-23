import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/api_exception.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../models/job_draft.dart';
import '../../../models/job_listing.dart';
import '../../../repositories/repositories_provider.dart';
import '../providers/jobs_provider.dart';

class AdminJobsScreen extends ConsumerWidget {
  const AdminJobsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final jobs = ref.watch(adminJobsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Jobs'),
        actions: [
          IconButton(
            tooltip: 'Create job',
            onPressed: () => _editJob(context, ref),
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      body: jobs.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ErrorStateView(
          title: 'Unable to load jobs',
          message: error.toString(),
          onRetry: () => ref.invalidate(adminJobsProvider),
        ),
        data: (items) {
          if (items.isEmpty) {
            return EmptyStateView(
              icon: Icons.work_outline_rounded,
              title: 'No jobs yet',
              message: 'Create a job listing to publish it for candidates.',
              actionLabel: 'Create job',
              onAction: () => _editJob(context, ref),
            );
          }
          return RefreshIndicator(
            onRefresh: () => ref.refresh(adminJobsProvider.future),
            child: ListView.separated(
              padding: const EdgeInsets.all(20),
              itemCount: items.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) => _JobAdminCard(
                job: items[index],
                onEdit: () => _editJob(context, ref, items[index]),
                onDelete: () => _deleteJob(context, ref, items[index]),
                onPublish: () =>
                    _changeStatus(context, ref, items[index], publish: true),
                onClose: () =>
                    _changeStatus(context, ref, items[index], publish: false),
                onPause: () => _setStatus(context, ref, items[index], 'PAUSED'),
                onResume: () => _setStatus(context, ref, items[index], 'PUBLISHED'),
              ),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _editJob(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Create job'),
      ),
    );
  }

  Future<void> _editJob(
    BuildContext context,
    WidgetRef ref, [
    JobListing? job,
  ]) async {
    final draft = await showDialog<JobDraft>(
      context: context,
      builder: (context) => JobEditorDialog(job: job),
    );
    if (draft == null) return;

    try {
      final repository = ref.read(jobRepositoryProvider);
      if (job == null) {
        await repository.createJob(draft);
      } else {
        await repository.updateJob(job.id, draft);
      }
      ref.invalidate(adminJobsProvider);
      if (context.mounted) {
        _showMessage(context, job == null ? 'Job created.' : 'Job updated.');
      }
    } on ApiException catch (error) {
      if (context.mounted) _showMessage(context, error.message);
    } on FormatException catch (error) {
      if (context.mounted) _showMessage(context, error.message);
    }
  }

  Future<void> _deleteJob(
    BuildContext context,
    WidgetRef ref,
    JobListing job,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete job?'),
        content: Text('Delete "${job.title}"? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await ref.read(jobRepositoryProvider).deleteJob(job.id);
      ref.invalidate(adminJobsProvider);
      if (context.mounted) _showMessage(context, 'Job deleted.');
    } on ApiException catch (error) {
      if (context.mounted) _showMessage(context, error.message);
    }
  }

  Future<void> _changeStatus(
    BuildContext context,
    WidgetRef ref,
    JobListing job, {
    required bool publish,
  }) async {
    try {
      final repository = ref.read(jobRepositoryProvider);
      if (publish) {
        await repository.publishJob(job.id);
      } else {
        await repository.closeJob(job.id);
      }
      ref.invalidate(adminJobsProvider);
      if (context.mounted) {
        _showMessage(context, publish ? 'Job published.' : 'Job closed.');
      }
    } on ApiException catch (error) {
      if (context.mounted) _showMessage(context, error.message);
    } on FormatException catch (error) {
      if (context.mounted) _showMessage(context, error.message);
    }
  }

  Future<void> _setStatus(
    BuildContext context,
    WidgetRef ref,
    JobListing job,
    String status,
  ) async {
    try {
      await ref.read(jobRepositoryProvider).setJobStatus(job.id, status);
      ref.invalidate(adminJobsProvider);
      if (context.mounted) _showMessage(context, status == 'PAUSED' ? 'Job paused.' : 'Job resumed.');
    } on ApiException catch (error) {
      if (context.mounted) _showMessage(context, error.message);
    } on FormatException catch (error) {
      if (context.mounted) _showMessage(context, error.message);
    }
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}

class _JobAdminCard extends StatelessWidget {
  const _JobAdminCard({
    required this.job,
    required this.onEdit,
    required this.onDelete,
    required this.onPublish,
    required this.onClose,
    required this.onPause,
    required this.onResume,
  });

  final JobListing job;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onPublish;
  final VoidCallback onClose;
  final VoidCallback onPause;
  final VoidCallback onResume;

  @override
  Widget build(BuildContext context) {
    final status = job.status ?? 'DRAFT';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(job.title),
              subtitle: Text('${job.companyName} · ${job.location}'),
              trailing: Chip(label: Text(status)),
            ),
            Wrap(
              spacing: 8,
              children: [
                TextButton.icon(
                  onPressed: status == 'CLOSED' ? null : onEdit,
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Edit'),
                ),
                TextButton.icon(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Delete'),
                ),
                if (status == 'DRAFT')
                  FilledButton.tonalIcon(
                    onPressed: onPublish,
                    icon: const Icon(Icons.publish),
                    label: const Text('Publish'),
                  ),
                if (status == 'PUBLISHED')
                  TextButton.icon(
                    onPressed: onPause,
                    icon: const Icon(Icons.pause_circle_outline),
                    label: const Text('Pause'),
                  ),
                if (status == 'PAUSED')
                  FilledButton.tonalIcon(
                    onPressed: onResume,
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('Resume'),
                  ),
                if (status == 'PUBLISHED' || status == 'PAUSED')
                  FilledButton.tonalIcon(
                    onPressed: onClose,
                    icon: const Icon(Icons.close),
                    label: const Text('Close'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class JobEditorDialog extends StatefulWidget {
  const JobEditorDialog({super.key, this.job});

  final JobListing? job;

  @override
  State<JobEditorDialog> createState() => _JobEditorDialogState();
}

class _JobEditorDialogState extends State<JobEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _company;
  late final TextEditingController _location;
  late final TextEditingController _employmentType;
  late final TextEditingController _experienceLevel;
  late final TextEditingController _salaryMin;
  late final TextEditingController _salaryMax;
  late final TextEditingController _skills;

  @override
  void initState() {
    super.initState();
    final job = widget.job;
    _title = TextEditingController(text: job?.title ?? '');
    _description = TextEditingController(text: job?.description ?? '');
    _company = TextEditingController(text: job?.companyName ?? '');
    _location = TextEditingController(text: job?.location ?? '');
    _employmentType = TextEditingController(text: job?.jobType ?? 'FULL_TIME');
    _experienceLevel = TextEditingController(text: job?.experienceLevel ?? '');
    _salaryMin = TextEditingController(text: job?.salaryMin?.toString() ?? '');
    _salaryMax = TextEditingController(text: job?.salaryMax?.toString() ?? '');
    _skills = TextEditingController(text: job?.requiredSkills.join(', ') ?? '');
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _company.dispose();
    _location.dispose();
    _employmentType.dispose();
    _experienceLevel.dispose();
    _salaryMin.dispose();
    _salaryMax.dispose();
    _skills.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.job == null ? 'Create job' : 'Edit job'),
      content: SizedBox(
        width: 520,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _field(_title, 'Job title', required: true),
                _field(_company, 'Company', required: true),
                _field(_location, 'Location', required: true),
                _field(_employmentType, 'Employment type', required: true),
                _field(_experienceLevel, 'Experience level'),
                Row(
                  children: [
                    Expanded(
                      child: _field(
                        _salaryMin,
                        'Minimum salary',
                        numeric: true,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _field(
                        _salaryMax,
                        'Maximum salary',
                        numeric: true,
                      ),
                    ),
                  ],
                ),
                _field(_skills, 'Required skills (comma separated)'),
                _field(
                  _description,
                  'Description',
                  required: true,
                  maxLines: 5,
                  minLength: 20,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(widget.job == null ? 'Create' : 'Save'),
        ),
      ],
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    bool required = false,
    bool numeric = false,
    int maxLines = 1,
    int? minLength,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: numeric
            ? const TextInputType.numberWithOptions(decimal: true)
            : null,
        decoration: InputDecoration(labelText: label),
        validator: (value) {
          final text = value?.trim() ?? '';
          if (required && text.isEmpty) return '$label is required.';
          if (minLength != null && text.length < minLength) {
            return '$label must contain at least $minLength characters.';
          }
          if (numeric && text.isNotEmpty) {
            final number = double.tryParse(text);
            if (number == null) return 'Enter a valid number.';
            if (number < 0) return '$label cannot be negative.';
          }
          return null;
        },
      ),
    );
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final minimum = double.tryParse(_salaryMin.text.trim());
    final maximum = double.tryParse(_salaryMax.text.trim());
    if (minimum != null && maximum != null && minimum > maximum) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Minimum salary cannot exceed maximum salary.'),
        ),
      );
      return;
    }

    Navigator.pop(
      context,
      JobDraft(
        title: _title.text.trim(),
        description: _description.text.trim(),
        companyName: _company.text.trim(),
        location: _location.text.trim(),
        employmentType: _employmentType.text.trim(),
        experienceLevel: _experienceLevel.text.trim().isEmpty
            ? null
            : _experienceLevel.text.trim(),
        salaryMin: minimum,
        salaryMax: maximum,
        requiredSkills: _skills.text
            .split(',')
            .map((skill) => skill.trim())
            .where((skill) => skill.isNotEmpty)
            .toList(),
      ),
    );
  }
}
