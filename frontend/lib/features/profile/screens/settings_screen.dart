import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/services/api_exception.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/section_header.dart';
import '../../../repositories/repositories_provider.dart';
import '../../authentication/providers/auth_provider.dart';
import '../providers/profile_provider.dart';

/// Portal settings screen for configuring API endpoint, connectivity test, and preferences.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late final TextEditingController _apiUrlController;
  bool _testingConnection = false;
  String? _connectionStatus;
  bool _connectionSuccess = false;

  @override
  void initState() {
    super.initState();
    _apiUrlController = TextEditingController(
      text: ref.read(appSettingsProvider).apiBaseUrl,
    );
  }

  @override
  void dispose() {
    _apiUrlController.dispose();
    super.dispose();
  }

  Future<bool> _saveEndpoint() async {
    final trimmed = _apiUrlController.text.trim();
    if (trimmed.isEmpty) return false;
    try {
      await ref.read(appSettingsProvider.notifier).setApiBaseUrl(trimmed);
    } on FormatException catch (error) {
      if (mounted) {
        setState(() {
          _connectionStatus = error.message;
          _connectionSuccess = false;
        });
      }
      return false;
    }
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('API endpoint saved: $trimmed')));
    }
    return true;
  }

  Future<void> _testConnection() async {
    if (!await _saveEndpoint()) return;
    setState(() {
      _testingConnection = true;
      _connectionStatus = null;
    });
    try {
      await ref.read(authRepositoryProvider).checkHealth();
      if (!mounted) return;
      setState(() {
        _testingConnection = false;
        _connectionSuccess = true;
        _connectionStatus = 'Connected successfully to backend API.';
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _testingConnection = false;
        _connectionSuccess = false;
        _connectionStatus = e.message;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _testingConnection = false;
        _connectionSuccess = false;
        _connectionStatus = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final padding = Responsive.pagePadding(context);
    final settings = ref.watch(appSettingsProvider);
    final auth = ref.watch(authProvider).value;

    return SingleChildScrollView(
      padding: padding,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionHeader(
              title: 'Settings',
              subtitle: 'Configure Career Portal API connection, notifications, and session preferences.',
            ),
            const SizedBox(height: 20),

            AppCard(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Backend API Configuration',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'All resume uploads, AI analysis scores, job listings, and profile data are fetched from this endpoint.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _apiUrlController,
                    decoration: InputDecoration(
                      labelText: 'API Base URL',
                      hintText: AppConstants.defaultApiBaseUrl,
                      prefixIcon: Icon(Icons.dns_outlined),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      FilledButton.icon(
                        onPressed: () async {
                          await _saveEndpoint();
                        },
                        icon: const Icon(Icons.save_outlined, size: 18),
                        label: const Text('Save Endpoint'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _testingConnection ? null : _testConnection,
                        icon: _testingConnection
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(
                                Icons.wifi_tethering_rounded,
                                size: 18,
                              ),
                        label: const Text('Test API Connection'),
                      ),
                      TextButton(
                        onPressed: () async {
                          _apiUrlController.text =
                              AppConstants.defaultApiBaseUrl;
                          await _saveEndpoint();
                        },
                        child: const Text('Reset to Default'),
                      ),
                    ],
                  ),
                  if (_connectionStatus != null) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _connectionSuccess
                            ? AppColors.lightGreen
                            : AppColors.errorSurface,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _connectionSuccess
                                ? Icons.check_circle_outline_rounded
                                : Icons.error_outline_rounded,
                            color: _connectionSuccess
                                ? AppColors.darkGreen
                                : AppColors.error,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _connectionStatus!,
                              style: TextStyle(
                                color: _connectionSuccess
                                    ? AppColors.darkGreen
                                    : AppColors.error,
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 18),

            AppCard(
              padding: const EdgeInsets.all(22),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Local Profile Data',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Clear cached saved jobs and local profile privacy preferences.',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final confirmed = await showDialog<bool>(
                        context: context,
                        builder: (dialogContext) => AlertDialog(
                          title: const Text('Reset local profile data?'),
                          content: const Text(
                            'This clears cached saved jobs and restores default local privacy settings. Your server account remains unchanged.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () =>
                                  Navigator.pop(dialogContext, false),
                              child: const Text('Cancel'),
                            ),
                            FilledButton(
                              onPressed: () =>
                                  Navigator.pop(dialogContext, true),
                              child: const Text('Reset Local Data'),
                            ),
                          ],
                        ),
                      );
                      if (confirmed != true || !context.mounted) return;
                      await ref
                          .read(appSettingsProvider.notifier)
                          .clearLocalProfileData();
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Local profile cache reset.'),
                        ),
                      );
                    },
                    icon: const Icon(Icons.delete_sweep_outlined, size: 18),
                    label: const Text('Reset Local Data'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            AppCard(
              padding: const EdgeInsets.all(22),
              child: Material(
                color: Colors.transparent,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Notification Preferences',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 10),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      activeThumbColor: AppColors.primaryGreen,
                      title: const Text('Resume Analysis Email Alerts'),
                      subtitle: const Text(
                        'Receive notifications when AI ATS evaluations complete.',
                      ),
                      value: settings.emailAlerts,
                      onChanged: (val) => ref
                          .read(appSettingsProvider.notifier)
                          .setEmailAlerts(val),
                    ),
                    const Divider(),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      activeThumbColor: AppColors.primaryGreen,
                      title: const Text('Job Match Notifications'),
                      subtitle: const Text(
                        'Get alerted when high-compatibility roles are posted.',
                      ),
                      value: settings.jobMatchAlerts,
                      onChanged: (val) => ref
                          .read(appSettingsProvider.notifier)
                          .setJobMatchAlerts(val),
                    ),
                    const Divider(),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      activeThumbColor: AppColors.primaryGreen,
                      title: const Text('Weekly Progress Digest'),
                      subtitle: const Text(
                        'Receive a weekly summary of ATS trends and applications.',
                      ),
                      value: settings.weeklyDigest,
                      onChanged: (val) => ref
                          .read(appSettingsProvider.notifier)
                          .setWeeklyDigest(val),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),

            AppCard(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Profile Privacy',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Control local profile visibility preferences. These settings are stored on this device.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    activeThumbColor: AppColors.primaryGreen,
                    title: const Text('Available for opportunities'),
                    subtitle: const Text(
                      'Show availability status on your profile.',
                    ),
                    value: settings.profileAvailable,
                    onChanged: (value) => ref
                        .read(appSettingsProvider.notifier)
                        .setProfileAvailable(value),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    activeThumbColor: AppColors.primaryGreen,
                    title: const Text('Hide phone number'),
                    subtitle: const Text(
                      'Do not show your phone number in profile details.',
                    ),
                    value: settings.hidePhone,
                    onChanged: (value) =>
                        ref.read(appSettingsProvider.notifier).setHidePhone(value),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    activeThumbColor: AppColors.primaryGreen,
                    title: const Text('Hide email address'),
                    subtitle: const Text(
                      'Do not show your email address in profile details.',
                    ),
                    value: settings.hideEmail,
                    onChanged: (value) =>
                        ref.read(appSettingsProvider.notifier).setHideEmail(value),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            AppCard(
              padding: const EdgeInsets.all(22),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Account Session',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          auth?.isAuthenticated == true
                              ? 'Signed in as ${auth!.user?.email}'
                              : 'Currently in unauthenticated preview mode.',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  if (auth?.isAuthenticated == true)
                    OutlinedButton.icon(
                      onPressed: () async {
                        await ref.read(authProvider.notifier).logout();
                        if (context.mounted) context.go(AppRoutes.auth);
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.error,
                      ),
                      icon: const Icon(Icons.logout_rounded, size: 18),
                      label: const Text('Logout'),
                    )
                  else
                    FilledButton.icon(
                      onPressed: () => context.go(AppRoutes.auth),
                      icon: const Icon(Icons.login_rounded, size: 18),
                      label: const Text('Sign In'),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
