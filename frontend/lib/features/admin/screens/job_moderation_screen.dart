import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/app_card.dart';
import '../../../models/job_listing.dart';
import '../../../repositories/repositories_provider.dart';

class JobModerationScreen extends ConsumerStatefulWidget {
  const JobModerationScreen({super.key});

  @override
  ConsumerState<JobModerationScreen> createState() =>
      _JobModerationScreenState();
}

class _JobModerationScreenState extends ConsumerState<JobModerationScreen> {
  final _search = TextEditingController();
  String? _filter;
  int _page = 0;
  int _totalPages = 0;
  List<JobListing> _jobs = const [];
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load({int? page}) async {
    if (page != null) _page = page;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await ref
          .read(adminRepositoryProvider)
          .searchJobs(
            search: _search.text,
            moderationStatus: _filter,
            page: _page,
          );
      if (mounted) {
        setState(() {
          _jobs = result.items;
          _totalPages = result.totalPages;
          _loading = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error.toString();
          _loading = false;
        });
      }
    }
  }

  Future<void> _moderate(JobListing job, String status) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('$status job?'),
        content: Text(
          '${job.title} at ${job.companyName} will be marked $status.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _saving = true);
    try {
      await ref.read(adminRepositoryProvider).moderateJob(job.id, status);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Job marked $status.')));
        await _load();
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(24),
    children: [
      Text('Job Moderation', style: Theme.of(context).textTheme.headlineMedium),
      const SizedBox(height: 16),
      AppCard(
        child: Column(
          children: [
            TextField(
              controller: _search,
              onSubmitted: (_) => _load(page: 0),
              decoration: InputDecoration(
                labelText: 'Search title, company, or location',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  onPressed: () => _load(page: 0),
                  icon: const Icon(Icons.arrow_forward),
                ),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButton<String?>(
              value: _filter,
              hint: const Text('All moderation statuses'),
              items: const [
                DropdownMenuItem(
                  value: null,
                  child: Text('All moderation statuses'),
                ),
                DropdownMenuItem(value: 'APPROVED', child: Text('Approved')),
                DropdownMenuItem(value: 'REJECTED', child: Text('Rejected')),
                DropdownMenuItem(
                  value: 'DEACTIVATED',
                  child: Text('Deactivated'),
                ),
                DropdownMenuItem(value: 'SUSPENDED', child: Text('Suspended')),
              ],
              onChanged: (value) {
                setState(() {
                  _filter = value;
                  _page = 0;
                });
                _load(page: 0);
              },
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      if (_loading)
        const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: CircularProgressIndicator(),
          ),
        )
      else if (_error != null)
        AppCard(
          child: Column(
            children: [
              Text('Could not load jobs: $_error'),
              TextButton(onPressed: _load, child: const Text('Retry')),
            ],
          ),
        )
      else if (_jobs.isEmpty)
        const AppCard(child: Text('No jobs match these filters.'))
      else
        for (final job in _jobs) _jobCard(job),
      if (!_loading && _totalPages > 1)
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextButton(
              onPressed: _page == 0 ? null : () => _load(page: _page - 1),
              child: const Text('Previous'),
            ),
            Text('Page ${_page + 1} of $_totalPages'),
            TextButton(
              onPressed: _page + 1 >= _totalPages
                  ? null
                  : () => _load(page: _page + 1),
              child: const Text('Next'),
            ),
          ],
        ),
      if (_saving) const LinearProgressIndicator(),
    ],
  );

  Widget _jobCard(JobListing job) => AppCard(
    margin: const EdgeInsets.only(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(job.title, style: Theme.of(context).textTheme.titleMedium),
        Text('${job.companyName} • ${job.location}'),
        const SizedBox(height: 4),
        Text(
          'Publication: ${job.status ?? 'Unknown'}  •  Moderation: ${job.moderationStatus ?? 'APPROVED'}',
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          children: [
            for (final status in [
              'APPROVED',
              'REJECTED',
              'DEACTIVATED',
              'SUSPENDED',
            ])
              OutlinedButton(
                onPressed: _saving || job.moderationStatus == status
                    ? null
                    : () => _moderate(job, status),
                child: Text(status[0] + status.substring(1).toLowerCase()),
              ),
          ],
        ),
      ],
    ),
  );
}
