import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/app_card.dart';
import '../../authentication/providers/auth_provider.dart';
import '../../../models/admin_user.dart';
import '../../../repositories/repositories_provider.dart';

class AdminUsersScreen extends ConsumerStatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  ConsumerState<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends ConsumerState<AdminUsersScreen> {
  final _search = TextEditingController();
  String? _role;
  String? _status;
  int _page = 0;
  int _totalPages = 0;
  List<AdminUser> _users = const [];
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
          .searchUsers(
            search: _search.text,
            role: _role,
            status: _status,
            page: _page,
          );
      if (mounted) {
        setState(() {
          _users = result.items;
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

  Future<void> _confirmChange(
    AdminUser user, {
    String? status,
    String? role,
  }) async {
    final value = status ?? role!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          status == null ? 'Change user role?' : 'Change account status?',
        ),
        content: Text('Set ${user.email} to $value?'),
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
      final repo = ref.read(adminRepositoryProvider);
      if (status != null) {
        await repo.updateUserStatus(user.id, status);
      } else {
        await repo.updateUserRole(user.id, role!);
      }
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('User updated.')));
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
      Text(
        'User Management',
        style: Theme.of(context).textTheme.headlineMedium,
      ),
      const SizedBox(height: 16),
      AppCard(
        child: Column(
          children: [
            TextField(
              controller: _search,
              onSubmitted: (_) => _load(page: 0),
              decoration: InputDecoration(
                labelText: 'Search name or email',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  onPressed: () => _load(page: 0),
                  icon: const Icon(Icons.arrow_forward),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              children: [
                DropdownButton<String?>(
                  value: _role,
                  hint: const Text('All roles'),
                  items: const [
                    DropdownMenuItem(value: null, child: Text('All roles')),
                    DropdownMenuItem(
                      value: 'CANDIDATE',
                      child: Text('Candidate'),
                    ),
                    DropdownMenuItem(value: 'ADMIN', child: Text('Admin')),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _role = value;
                      _page = 0;
                    });
                    _load(page: 0);
                  },
                ),
                DropdownButton<String?>(
                  value: _status,
                  hint: const Text('All statuses'),
                  items: const [
                    DropdownMenuItem(value: null, child: Text('All statuses')),
                    DropdownMenuItem(value: 'ACTIVE', child: Text('Active')),
                    DropdownMenuItem(
                      value: 'SUSPENDED',
                      child: Text('Suspended'),
                    ),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _status = value;
                      _page = 0;
                    });
                    _load(page: 0);
                  },
                ),
              ],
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
              Text('Could not load users: $_error'),
              TextButton(onPressed: _load, child: const Text('Retry')),
            ],
          ),
        )
      else if (_users.isEmpty)
        const AppCard(child: Text('No users match these filters.'))
      else
        for (final user in _users) _userCard(user),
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

  Widget _userCard(AdminUser user) {
    final isSelf = ref.read(authProvider).value?.user?.email == user.email;
    return AppCard(
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(user.name, style: Theme.of(context).textTheme.titleMedium),
          Text(user.email),
          const SizedBox(height: 4),
          Text('Role: ${user.role}  •  Status: ${user.status}'),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [
              OutlinedButton(
                onPressed: _saving || (isSelf && user.status == 'ACTIVE')
                    ? null
                    : () => _confirmChange(
                        user,
                        status: user.status == 'ACTIVE'
                            ? 'SUSPENDED'
                            : 'ACTIVE',
                      ),
                child: Text(user.status == 'ACTIVE' ? 'Suspend' : 'Activate'),
              ),
              PopupMenuButton<String>(
                enabled: !_saving && !isSelf,
                tooltip: 'Change role',
                onSelected: (role) => _confirmChange(user, role: role),
                itemBuilder: (context) => [
                  if (user.role != 'CANDIDATE')
                    const PopupMenuItem(
                      value: 'CANDIDATE',
                      child: Text('Assign Candidate'),
                    ),
                  if (user.role != 'ADMIN')
                    const PopupMenuItem(
                      value: 'ADMIN',
                      child: Text('Assign Admin'),
                    ),
                ],
                child: const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text('Change Role'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
