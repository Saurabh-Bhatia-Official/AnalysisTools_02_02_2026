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

  Future<void> _saveEndpoint() async {
    final trimmed = _apiUrlController.text.trim();
    if (trimmed.isEmpty) return;
    await ref.read(appSettingsProvider.notifier).setApiBaseUrl(trimmed);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('API endpoint saved: $trimmed')),
      );
    }
  }

  Future<void> _testConnection() async {
    await _saveEndpoint();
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

  Future<void> _savePreference(Future<void> Function() save) async {
    try {
      await save();
    } on Exception catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save setting: $error')),
        );
      }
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
              subtitle:
                  'Configure Career Portal API connection, notifications, and session preferences.',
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
                    decoration: const InputDecoration(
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
                        onPressed: _saveEndpoint,
                        icon: const Icon(Icons.save_outlined, size: 18),
                        label: const Text('Save Endpoint'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _testingConnection ? null : _testConnection,
                        icon: _testingConnection
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.wifi_tethering_rounded, size: 18),
                        label: const Text('Test API Connection'),
                      ),
                      TextButton(
                        onPressed: () {
                          _apiUrlController.text =
                              AppConstants.defaultApiBaseUrl;
                          _saveEndpoint();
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
<<<<<<< Updated upstream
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
=======
              child: Material(
                color: Colors.transparent,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Notification preferences',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'These preferences are saved on this device. Email and push delivery preferences are not supported by the current API.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 10),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      activeThumbColor: AppColors.primaryGreen,
                      title: const Text('Resume analysis email preference'),
                      subtitle: const Text(
                        'Local preference only; an email will not be sent.',
                      ),
                      value: settings.emailAlerts,
                      onChanged: (val) => _savePreference(
                        () => ref
                            .read(appSettingsProvider.notifier)
                            .setEmailAlerts(val),
                      ),
                    ),
                    const Divider(),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      activeThumbColor: AppColors.primaryGreen,
                      title: const Text('Job Match Notifications'),
                      subtitle: const Text(
                        'Local preference only; job alerts appear in the in-app notification center.',
                      ),
                      value: settings.jobMatchAlerts,
                      onChanged: (val) => _savePreference(
                        () => ref
                            .read(appSettingsProvider.notifier)
                            .setJobMatchAlerts(val),
                      ),
                    ),
                    const Divider(),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      activeThumbColor: AppColors.primaryGreen,
                      title: const Text('Weekly digest preference'),
                      subtitle: const Text(
                        'Saved locally; scheduled digest delivery is unavailable.',
                      ),
                      value: settings.weeklyDigest,
                      onChanged: (val) => _savePreference(
                        () => ref
                            .read(appSettingsProvider.notifier)
                            .setWeeklyDigest(val),
                      ),
                    ),
                    const Divider(),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      activeThumbColor: AppColors.primaryGreen,
                      title: const Text('Push notification preference'),
                      subtitle: const Text(
                        'Saved locally; push delivery and device registration are unavailable.',
                      ),
                      value: settings.pushAlerts,
                      onChanged: (val) => _savePreference(
                        () => ref
                            .read(appSettingsProvider.notifier)
                            .setPushAlerts(val),
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: OutlinedButton.icon(
                        onPressed: () => context.go(AppRoutes.notifications),
                        icon: const Icon(Icons.notifications_outlined),
                        label: const Text('View in-app notification history'),
                      ),
                    ),
                  ],
                ),
>>>>>>> Stashed changes
              ),
            ),
            const SizedBox(height: 18),

            AppCard(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Profile privacy',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'These controls are stored on this device. The profile API does not currently publish privacy or visibility settings.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 10),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    activeThumbColor: AppColors.primaryGreen,
                    title: const Text('Profile discoverable'),
                    subtitle: const Text(
                      'Local preference; it does not change server visibility.',
                    ),
                    value: settings.profileDiscoverable,
                    onChanged: (value) => _savePreference(
                      () => ref
                          .read(appSettingsProvider.notifier)
                          .setProfileDiscoverable(value),
                    ),
                  ),
                  const Divider(),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    activeThumbColor: AppColors.primaryGreen,
                    title: const Text('Show contact details'),
                    subtitle: const Text(
                      'Local preference; no public contact endpoint is available.',
                    ),
                    value: settings.showContactDetails,
                    onChanged: (value) => _savePreference(
                      () => ref
                          .read(appSettingsProvider.notifier)
                          .setShowContactDetails(value),
                    ),
                  ),
                  const Divider(),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    activeThumbColor: AppColors.primaryGreen,
                    title: const Text('Open to work'),
                    subtitle: const Text(
                      'Local preference; it is not sent to recruiters.',
                    ),
                    value: settings.openToWork,
                    onChanged: (value) => _savePreference(
                      () => ref
                          .read(appSettingsProvider.notifier)
                          .setOpenToWork(value),
                    ),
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
