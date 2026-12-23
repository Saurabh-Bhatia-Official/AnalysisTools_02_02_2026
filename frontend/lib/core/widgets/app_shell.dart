import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/authentication/providers/auth_provider.dart';
import '../../features/job_matching/providers/jobs_provider.dart';
import '../../features/notifications/providers/notifications_provider.dart';
import '../../features/profile/providers/profile_provider.dart';
import '../../repositories/repositories_provider.dart';
import '../constants/app_colors.dart';
import '../constants/app_constants.dart';
import '../routing/app_routes.dart';
import '../services/push_registration_service.dart';
import '../utils/formatters.dart';
import '../utils/responsive.dart';

class _NavItem {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.route,
    required this.section,
    this.adminOnly = false,
    this.candidateOnly = false,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final String route;
  final String section;
  final bool adminOnly;
  final bool candidateOnly;
}

const List<_NavItem> _sidebarItems = [
  _NavItem(
    label: 'Dashboard',
    icon: Icons.dashboard_outlined,
    activeIcon: Icons.dashboard_rounded,
    route: AppRoutes.dashboard,
    section: 'OVERVIEW',
  ),
  _NavItem(
    label: 'Notifications',
    icon: Icons.notifications_none_rounded,
    activeIcon: Icons.notifications_rounded,
    route: AppRoutes.notifications,
    section: 'OVERVIEW',
  ),
  _NavItem(
    label: 'Job Alerts',
    icon: Icons.notifications_active_outlined,
    activeIcon: Icons.notifications_active_rounded,
    route: AppRoutes.jobAlerts,
    section: 'CAREER',
    candidateOnly: true,
  ),
  _NavItem(
    label: 'My Resumes',
    icon: Icons.description_outlined,
    activeIcon: Icons.description_rounded,
    route: AppRoutes.myResumes,
    section: 'OVERVIEW',
    candidateOnly: true,
  ),
  _NavItem(
    label: 'Upload Resume',
    icon: Icons.cloud_upload_outlined,
    activeIcon: Icons.cloud_upload_rounded,
    route: AppRoutes.uploadResume,
    section: 'AI TOOLS',
    candidateOnly: true,
  ),
  _NavItem(
    label: 'AI Analysis',
    icon: Icons.auto_awesome_outlined,
    activeIcon: Icons.auto_awesome_rounded,
    route: AppRoutes.analysis,
    section: 'AI TOOLS',
  ),
  _NavItem(
    label: 'Analysis Results',
    icon: Icons.analytics_outlined,
    activeIcon: Icons.analytics_rounded,
    route: AppRoutes.analysisResults,
    section: 'AI TOOLS',
  ),
  _NavItem(
    label: 'AI Provider Keys',
    icon: Icons.key_outlined,
    activeIcon: Icons.key_rounded,
    route: AppRoutes.aiProviderKeys,
    section: 'AI TOOLS',
  ),
  _NavItem(
    label: 'Matching Jobs',
    icon: Icons.work_outline_rounded,
    activeIcon: Icons.work_rounded,
    route: AppRoutes.jobs,
    section: 'CAREER',
  ),
  _NavItem(
    label: 'Manage Jobs',
    icon: Icons.edit_note_outlined,
    activeIcon: Icons.edit_note_rounded,
    route: AppRoutes.adminJobs,
    section: 'CAREER',
    adminOnly: true,
  ),
  _NavItem(
    label: 'Moderate Jobs',
    icon: Icons.gavel_outlined,
    activeIcon: Icons.gavel_rounded,
    route: AppRoutes.jobModeration,
    section: 'ADMINISTRATION',
    adminOnly: true,
  ),
  _NavItem(
    label: 'Manage Users',
    icon: Icons.manage_accounts_outlined,
    activeIcon: Icons.manage_accounts_rounded,
    route: AppRoutes.adminUsers,
    section: 'ADMINISTRATION',
    adminOnly: true,
  ),
  _NavItem(
    label: 'Applied Jobs',
    icon: Icons.fact_check_outlined,
    activeIcon: Icons.fact_check_rounded,
    route: AppRoutes.appliedJobs,
    section: 'CAREER',
    candidateOnly: true,
  ),
  _NavItem(
    label: 'Saved Jobs',
    icon: Icons.bookmark_outline_rounded,
    activeIcon: Icons.bookmark_rounded,
    route: AppRoutes.savedJobs,
    section: 'CAREER',
    candidateOnly: true,
  ),
  _NavItem(
    label: 'Interview Prep',
    icon: Icons.psychology_outlined,
    activeIcon: Icons.psychology_rounded,
    route: AppRoutes.interviewPrep,
    section: 'CAREER',
    candidateOnly: true,
  ),
  _NavItem(
    label: 'Track Progress',
    icon: Icons.trending_up_outlined,
    activeIcon: Icons.trending_up_rounded,
    route: AppRoutes.progress,
    section: 'CAREER',
    candidateOnly: true,
  ),
  _NavItem(
    label: 'Profile',
    icon: Icons.person_outline_rounded,
    activeIcon: Icons.person_rounded,
    route: AppRoutes.profile,
    section: 'ACCOUNT',
  ),
  _NavItem(
    label: 'Settings',
    icon: Icons.settings_outlined,
    activeIcon: Icons.settings_rounded,
    route: AppRoutes.settings,
    section: 'ACCOUNT',
  ),
];

/// Responsive SaaS application shell with persistent/collapsible sidebar and mobile bottom bar.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, required this.currentPath, required this.child});

  final String currentPath;
  final Widget child;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  final TextEditingController _quickSearchController = TextEditingController();
  bool _pushInitialized = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initPushIfNeeded());
  }

  void _initPushIfNeeded() {
    if (_pushInitialized || !mounted) return;
    final auth = ref.read(authProvider).value;
    if (auth?.isAuthenticated != true) return;
    _pushInitialized = true;
    ref
        .read(pushRegistrationServiceProvider)
        .startListening(
          onForegroundMessage: _handleForegroundPush,
          onNotificationTap: _handleNotificationTap,
        );
  }

  void _handleForegroundPush(PushNotificationPayload payload) {
    if (!mounted) return;
    ref.invalidate(unreadNotificationCountProvider);
    ref.invalidate(notificationCenterProvider);
    final title = payload.title?.trim();
    final body = payload.body?.trim();
    final text = [
      if (title != null && title.isNotEmpty) title,
      if (body != null && body.isNotEmpty) body,
    ].join(': ');
    if (text.isEmpty) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        action: SnackBarAction(
          label: 'View',
          onPressed: () => _handleNotificationTap(payload),
        ),
      ),
    );
  }

  Future<void> _handleNotificationTap(PushNotificationPayload payload) async {
    if (!mounted) return;
    ref.invalidate(unreadNotificationCountProvider);
    ref.invalidate(notificationCenterProvider);
    final type = payload.relatedEntityType;
    final id = payload.relatedEntityId;
    if (type == 'APPLICATION' && id != null && id.isNotEmpty) {
      ref.invalidate(applicationHistoryProvider(id));
      ref.invalidate(myApplicationsProvider);
      context.push(AppRoutes.applicationHistory(id));
      return;
    }
    if (type == 'JOB' && id != null && id.isNotEmpty) {
      try {
        final job = await ref.read(jobDetailsProvider(id).future);
        if (!mounted) return;
        context.push(AppRoutes.jobDetails, extra: job);
        return;
      } catch (_) {
        // Fall through to notifications screen if job lookup fails.
      }
    }
    if (mounted) {
      context.go(AppRoutes.notifications);
    }
  }

  @override
  void dispose() {
    _quickSearchController.dispose();
    super.dispose();
  }

  void _handleQuickSearch(String query) {
    ref.read(jobFilterProvider.notifier).setQuery(query);
    if (widget.currentPath != AppRoutes.jobs) {
      context.go(AppRoutes.jobs);
    } else {
      ref.read(matchingJobsProvider.notifier).search();
    }
  }

  Future<void> _handleLogout() async {
    await ref.read(authProvider.notifier).logout();
    if (mounted) {
      context.go(AppRoutes.auth);
    }
  }

  int _mobileTabIndex(String path) {
    if (path == AppRoutes.dashboard || path == AppRoutes.notifications) {
      return 0;
    }
    if (path == AppRoutes.uploadResume ||
        path == AppRoutes.analysis ||
        path == AppRoutes.analysisResults ||
        path == AppRoutes.aiProviderKeys ||
        path == AppRoutes.myResumes) {
      return 1;
    }
    if (path == AppRoutes.jobs ||
        path == AppRoutes.jobDetails ||
        path == AppRoutes.adminJobs ||
        path == AppRoutes.jobAlerts ||
        path == AppRoutes.appliedJobs ||
        path.startsWith('/applications/') ||
        path == AppRoutes.savedJobs) {
      return 2;
    }
    if (path == AppRoutes.interviewPrep || path == AppRoutes.progress) {
      return 3;
    }
    return 4;
  }

  String _pageTitle(String path) {
    if (path == AppRoutes.jobDetails) return 'Job Details';
    for (final item in _sidebarItems) {
      if (item.route == path) return item.label;
    }
    return AppConstants.appName;
  }

  @override
  Widget build(BuildContext context) {
    final screenType = Responsive.of(context);
    final isMobile = screenType == DeviceScreenType.mobile;
    final isTablet = screenType == DeviceScreenType.tablet;
    final settings = ref.watch(appSettingsProvider);
    final auth = ref.watch(authProvider).value;
    final unreadCount = auth?.isAuthenticated == true
        ? ref.watch(unreadNotificationCountProvider).value ?? 0
        : 0;
    final profile = ref.watch(profileProvider).value ?? auth?.user;

    // On tablet default to collapsed unless toggled; on desktop use user toggle.
    final collapsed = isTablet
        ? !settings.isSidebarCollapsed
        : settings.isSidebarCollapsed;

    if (isMobile) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  color: AppColors.white,
                  size: 17,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _pageTitle(widget.currentPath),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'Notifications',
              onPressed: () => context.go(AppRoutes.notifications),
              icon: Stack(
                clipBehavior: Clip.none,
                children: [
                  const Icon(
                    Icons.notifications_outlined,
                    color: AppColors.primaryGreen,
                  ),
                  if (unreadCount > 0)
                    Positioned(
                      right: -7,
                      top: -6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.error,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          unreadCount > 99 ? '99+' : '$unreadCount',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Upload Resume',
              onPressed: () => context.go(AppRoutes.uploadResume),
              icon: const Icon(
                Icons.cloud_upload_outlined,
                color: AppColors.primaryGreen,
              ),
            ),
          ],
          bottom: const PreferredSize(
            preferredSize: Size.fromHeight(1),
            child: Divider(height: 1),
          ),
        ),
        drawer: Drawer(
          backgroundColor: AppColors.white,
          child: SafeArea(
            child: _SidebarContent(
              currentPath: widget.currentPath,
              collapsed: false,
              userName: profile?.fullName,
              userEmail: profile?.email,
              userRole: auth?.user?.role ?? 'CANDIDATE',
              isGuest: auth?.isGuestPreview ?? true,
              onSelectRoute: (route) {
                Navigator.of(context).pop();
                context.go(route);
              },
              onLogout: () {
                Navigator.of(context).pop();
                _handleLogout();
              },
              onToggleCollapse: null,
            ),
          ),
        ),
        body: widget.child,
        bottomNavigationBar: NavigationBar(
          selectedIndex: _mobileTabIndex(widget.currentPath),
          onDestinationSelected: (idx) {
            switch (idx) {
              case 0:
                context.go(AppRoutes.dashboard);
              case 1:
                context.go(AppRoutes.uploadResume);
              case 2:
                context.go(AppRoutes.jobs);
              case 3:
                context.go(AppRoutes.interviewPrep);
              case 4:
                context.go(AppRoutes.profile);
            }
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard_rounded),
              label: 'Dashboard',
            ),
            NavigationDestination(
              icon: Icon(Icons.auto_awesome_outlined),
              selectedIcon: Icon(Icons.auto_awesome_rounded),
              label: 'Analyze',
            ),
            NavigationDestination(
              icon: Icon(Icons.work_outline_rounded),
              selectedIcon: Icon(Icons.work_rounded),
              label: 'Jobs',
            ),
            NavigationDestination(
              icon: Icon(Icons.psychology_outlined),
              selectedIcon: Icon(Icons.psychology_rounded),
              label: 'Prep',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded),
              label: 'Profile',
            ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Row(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeInOut,
            width: collapsed
                ? AppConstants.sidebarCollapsedWidth
                : AppConstants.sidebarExpandedWidth,
            decoration: const BoxDecoration(
              color: AppColors.white,
              border: Border(right: BorderSide(color: AppColors.border)),
            ),
            child: _SidebarContent(
              currentPath: widget.currentPath,
              collapsed: collapsed,
              userName: profile?.fullName,
              userEmail: profile?.email,
              userRole: auth?.user?.role ?? 'CANDIDATE',
              isGuest: !(auth?.isAuthenticated ?? false),
              onSelectRoute: (route) => context.go(route),
              onLogout: _handleLogout,
              onToggleCollapse: () =>
                  ref.read(appSettingsProvider.notifier).toggleSidebar(),
            ),
          ),
          Expanded(
            child: Column(
              children: [
                _DesktopTopBar(
                  title: _pageTitle(widget.currentPath),
                  searchController: _quickSearchController,
                  onSearchSubmitted: _handleQuickSearch,
                  onUploadTap: () => context.go(AppRoutes.uploadResume),
                  isAuthenticated: auth?.isAuthenticated ?? false,
                  onAuthTap: () => context.go(AppRoutes.auth),
                ),
                Expanded(child: widget.child),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DesktopTopBar extends StatelessWidget {
  const _DesktopTopBar({
    required this.title,
    required this.searchController,
    required this.onSearchSubmitted,
    required this.onUploadTap,
    required this.isAuthenticated,
    required this.onAuthTap,
  });

  final String title;
  final TextEditingController searchController;
  final ValueChanged<String> onSearchSubmitted;
  final VoidCallback onUploadTap;
  final bool isAuthenticated;
  final VoidCallback onAuthTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 70,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(width: 24),
          Expanded(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: TextField(
                controller: searchController,
                onSubmitted: onSearchSubmitted,
                decoration: InputDecoration(
                  hintText: 'Search matching job titles or skills...',
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  suffixIcon: IconButton(
                    tooltip: 'Search jobs',
                    icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                    onPressed: () => onSearchSubmitted(searchController.text),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          if (!isAuthenticated)
            OutlinedButton.icon(
              onPressed: onAuthTap,
              icon: const Icon(Icons.login_rounded, size: 18),
              label: const Text('Sign In'),
            ),
          if (!isAuthenticated) const SizedBox(width: 10),
          FilledButton.icon(
            onPressed: onUploadTap,
            icon: const Icon(Icons.cloud_upload_outlined, size: 18),
            label: const Text('Upload Resume'),
          ),
        ],
      ),
    );
  }
}

class _SidebarContent extends StatelessWidget {
  const _SidebarContent({
    required this.currentPath,
    required this.collapsed,
    required this.userName,
    required this.userEmail,
    required this.userRole,
    required this.isGuest,
    required this.onSelectRoute,
    required this.onLogout,
    required this.onToggleCollapse,
  });

  final String currentPath;
  final bool collapsed;
  final String? userName;
  final String? userEmail;
  final String userRole;
  final bool isGuest;
  final ValueChanged<String> onSelectRoute;
  final VoidCallback onLogout;
  final VoidCallback? onToggleCollapse;

  @override
  Widget build(BuildContext context) {
    String? lastSection;
    final visibleItems = _sidebarItems
        .where(
          (item) =>
              (!item.adminOnly || userRole == 'ADMIN') &&
              (!item.candidateOnly || userRole == 'CANDIDATE'),
        )
        .toList();

    return Column(
      children: [
        // Brand Header
        Container(
          height: 70,
          padding: EdgeInsets.symmetric(horizontal: collapsed ? 14 : 18),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: AppColors.border)),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  color: AppColors.white,
                  size: 20,
                ),
              ),
              if (!collapsed) ...[
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppConstants.appName,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primaryText,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        'Career Portal',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: AppColors.secondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (onToggleCollapse != null && !collapsed)
                IconButton(
                  tooltip: 'Collapse sidebar',
                  onPressed: onToggleCollapse,
                  icon: const Icon(
                    Icons.chevron_left_rounded,
                    color: AppColors.secondaryText,
                  ),
                ),
            ],
          ),
        ),
        if (onToggleCollapse != null && collapsed)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: IconButton(
              tooltip: 'Expand sidebar',
              onPressed: onToggleCollapse,
              icon: const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.secondaryText,
              ),
            ),
          ),

        // Navigation Items
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
            children: [
              for (final item in visibleItems) ...[
                if (!collapsed && item.section != lastSection) ...[
                  if (lastSection != null) const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 6),
                    child: Text(
                      item.section,
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.0,
                        color: AppColors.mutedText,
                      ),
                    ),
                  ),
                ],
                Builder(
                  builder: (context) {
                    lastSection = item.section;
                    final selected = currentPath == item.route;
                    return Tooltip(
                      message: collapsed ? item.label : '',
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Material(
                          color: selected
                              ? AppColors.lightGreen
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => onSelectRoute(item.route),
                            child: Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: collapsed ? 0 : 12,
                                vertical: 10,
                              ),
                              child: Row(
                                mainAxisAlignment: collapsed
                                    ? MainAxisAlignment.center
                                    : MainAxisAlignment.start,
                                children: [
                                  Icon(
                                    selected ? item.activeIcon : item.icon,
                                    size: 20,
                                    color: selected
                                        ? AppColors.primaryGreen
                                        : AppColors.secondaryText,
                                  ),
                                  if (!collapsed) ...[
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        item.label,
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: selected
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                          color: selected
                                              ? AppColors.darkGreen
                                              : AppColors.primaryText,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ],
          ),
        ),

        // User Card & Logout
        Container(
          padding: const EdgeInsets.all(12),
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: Column(
            children: [
              if (!collapsed)
                Container(
                  padding: const EdgeInsets.all(10),
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceSubtle,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: AppColors.lightGreen,
                        child: Text(
                          Formatters.initials(userName ?? 'Guest'),
                          style: const TextStyle(
                            color: AppColors.darkGreen,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              userName != null && userName!.isNotEmpty
                                  ? userName!
                                  : (isGuest
                                        ? 'Unauthenticated Session'
                                        : 'Portal User'),
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primaryText,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              userEmail != null && userEmail!.isNotEmpty
                                  ? userEmail!
                                  : 'Sign in to sync data',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.secondaryText,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              SizedBox(
                width: double.infinity,
                child: collapsed
                    ? IconButton(
                        tooltip: 'Logout',
                        onPressed: onLogout,
                        icon: const Icon(
                          Icons.logout_rounded,
                          color: AppColors.error,
                        ),
                      )
                    : OutlinedButton.icon(
                        onPressed: onLogout,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.error,
                          side: BorderSide(
                            color: AppColors.error.withValues(alpha: 0.3),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                        ),
                        icon: const Icon(Icons.logout_rounded, size: 18),
                        label: const Text('Logout'),
                      ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
