import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../models/job_alert.dart';
import '../providers/job_alerts_provider.dart';

class JobAlertsScreen extends ConsumerWidget {
  const JobAlertsScreen({super.key});

  Future<JobAlert?> _edit(BuildContext context, [JobAlert? current]) async {
    final name = TextEditingController(text: current?.name ?? '');
    final keywords = TextEditingController(text: current?.keywords ?? '');
    final title = TextEditingController(text: current?.jobTitle ?? '');
    final location = TextEditingController(text: current?.location ?? '');
    final type = TextEditingController(text: current?.jobType ?? '');
    final experience = TextEditingController(
      text: current?.experienceLevel ?? '',
    );
    final skills = TextEditingController(
      text: current?.skills.join(', ') ?? '',
    );
    final result = await showDialog<JobAlert>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(current == null ? 'Create job alert' : 'Edit job alert'),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: name,
                  decoration: const InputDecoration(labelText: 'Alert name *'),
                ),
                TextField(
                  controller: keywords,
                  decoration: const InputDecoration(
                    labelText: 'Keywords (comma separated)',
                  ),
                ),
                TextField(
                  controller: title,
                  decoration: const InputDecoration(labelText: 'Job title'),
                ),
                TextField(
                  controller: location,
                  decoration: const InputDecoration(labelText: 'Location'),
                ),
                TextField(
                  controller: type,
                  decoration: const InputDecoration(
                    labelText: 'Job type (e.g. Full-time)',
                  ),
                ),
                TextField(
                  controller: experience,
                  decoration: const InputDecoration(
                    labelText: 'Experience level',
                  ),
                ),
                TextField(
                  controller: skills,
                  decoration: const InputDecoration(
                    labelText: 'Skills (comma separated)',
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (name.text.trim().isEmpty ||
                  [
                    keywords,
                    title,
                    location,
                    type,
                    experience,
                    skills,
                  ].every((c) => c.text.trim().isEmpty)) {
                return;
              }
              Navigator.pop(
                context,
                JobAlert(
                  id: current?.id ?? '',
                  name: name.text.trim(),
                  keywords: _null(keywords.text),
                  jobTitle: _null(title.text),
                  location: _null(location.text),
                  jobType: _null(type.text),
                  experienceLevel: _null(experience.text),
                  skills: skills.text
                      .split(',')
                      .map((s) => s.trim())
                      .where((s) => s.isNotEmpty)
                      .toList(),
                  active: current?.active ?? true,
                ),
              );
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    for (final controller in [
      name,
      keywords,
      title,
      location,
      type,
      experience,
      skills,
    ]) {
      controller.dispose();
    }
    return result;
  }

  static String? _null(String text) => text.trim().isEmpty ? null : text.trim();

  Future<void> _createOrEdit(
    BuildContext context,
    WidgetRef ref, [
    JobAlert? alert,
  ]) async {
    final value = await _edit(context, alert);
    if (value == null) {
      return;
    }
    try {
      if (alert == null) {
        await ref.read(jobAlertsProvider.notifier).create(value);
      } else {
        await ref.read(jobAlertsProvider.notifier).updateAlert(value);
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alerts = ref.watch(jobAlertsProvider);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Job Alerts',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
            FilledButton.icon(
              onPressed: () => _createOrEdit(context, ref),
              icon: const Icon(Icons.add),
              label: const Text('Create alert'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        alerts.when(
          loading: () => const Center(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: CircularProgressIndicator(),
            ),
          ),
          error: (error, _) => Center(
            child: Column(
              children: [
                Text('Could not load job alerts: $error'),
                TextButton(
                  onPressed: () => ref.invalidate(jobAlertsProvider),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
          data: (items) => items.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(48),
                  child: Column(
                    children: [
                      Icon(Icons.notifications_active_outlined, size: 44),
                      SizedBox(height: 8),
                      Text('No job alerts yet'),
                    ],
                  ),
                )
              : Column(
                  children: [
                    for (final alert in items)
                      Card(
                        child: ListTile(
                          leading: Icon(
                            alert.active
                                ? Icons.notifications_active_outlined
                                : Icons.notifications_off_outlined,
                          ),
                          title: Text(alert.name),
                          subtitle: Text(
                            [
                                  alert.keywords,
                                  alert.jobTitle,
                                  alert.location,
                                  alert.jobType,
                                  alert.experienceLevel,
                                  ...alert.skills,
                                ]
                                .whereType<String>()
                                .where((s) => s.isNotEmpty)
                                .join(' · '),
                          ),
                          isThreeLine: true,
                          trailing: Wrap(
                            spacing: 0,
                            children: [
                              Switch(
                                value: alert.active,
                                onChanged: (value) async {
                                  try {
                                    await ref
                                        .read(jobAlertsProvider.notifier)
                                        .setActive(alert.id, value);
                                  } catch (error) {
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                            SnackBar(
                                              content: Text(error.toString()),
                                            ),
                                          );
                                    }
                                  }
                                },
                              ),
                              IconButton(
                                tooltip: 'Edit alert',
                                onPressed: () =>
                                    _createOrEdit(context, ref, alert),
                                icon: const Icon(Icons.edit_outlined),
                              ),
                              IconButton(
                                tooltip: 'Delete alert',
                                onPressed: () async {
                                  try {
                                    await ref
                                        .read(jobAlertsProvider.notifier)
                                        .delete(alert.id);
                                  } catch (error) {
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                            SnackBar(
                                              content: Text(error.toString()),
                                            ),
                                          );
                                    }
                                  }
                                },
                                icon: const Icon(Icons.delete_outline),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}
