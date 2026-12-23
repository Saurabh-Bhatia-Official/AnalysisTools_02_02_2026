import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/app_card.dart';
import '../../profile/providers/profile_provider.dart';
import '../providers/auth_provider.dart';
import '../widgets/auth_brand_panel.dart';

/// Module 1: Responsive Login and Sign-Up screen with split-screen desktop layout.
class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({
    super.key,
    this.successMessage,
    this.completeProfileAfterLogin = false,
  });

  final String? successMessage;
  final bool completeProfileAfterLogin;

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _isSignUp = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _isSubmitting = false;
  String? _errorMessage;
  Timer? _lockoutTimer;
  int _lockoutRemainingSeconds = 0;

  @override
  void initState() {
    super.initState();
    _queueSuccessMessage(widget.successMessage);
    _syncLockoutTimer();
  }

  void _syncLockoutTimer() {
    _lockoutTimer?.cancel();
    final deadline = ref.read(authLockoutUntilProvider);
    if (deadline == null || !deadline.isAfter(DateTime.now())) {
      _lockoutRemainingSeconds = 0;
      return;
    }
    _lockoutRemainingSeconds =
        deadline.difference(DateTime.now()).inSeconds + 1;
    _lockoutTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final currentDeadline = ref.read(authLockoutUntilProvider);
      if (currentDeadline == null || !currentDeadline.isAfter(DateTime.now())) {
        timer.cancel();
        ref.read(authLockoutUntilProvider.notifier).clear();
        setState(() => _lockoutRemainingSeconds = 0);
      } else {
        setState(() {
          _lockoutRemainingSeconds =
              currentDeadline.difference(DateTime.now()).inSeconds + 1;
        });
      }
    });
  }

  @override
  void didUpdateWidget(covariant AuthScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.successMessage != oldWidget.successMessage &&
        widget.successMessage != null) {
      _isSignUp = false;
      _errorMessage = null;
      _nameController.clear();
      _passwordController.clear();
      _confirmPasswordController.clear();
      _queueSuccessMessage(widget.successMessage);
    }
  }

  void _queueSuccessMessage(String? message) {
    if (message == null || message.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      }
    });
  }

  @override
  void dispose() {
    _lockoutTimer?.cancel();
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submitForm() async {
    if (_lockoutRemainingSeconds > 0) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final creatingAccount = _isSignUp;

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final notifier = ref.read(authProvider.notifier);
    final String? error = creatingAccount
        ? await notifier.register(
            fullName: _nameController.text.trim(),
            email: _emailController.text.trim(),
            password: _passwordController.text,
          )
        : await notifier.login(
            email: _emailController.text.trim(),
            password: _passwordController.text,
          );

    if (!mounted) return;
    _syncLockoutTimer();
    setState(() => _isSubmitting = false);

    if (error != null) {
      setState(() => _errorMessage = error);
      return;
    }

    if (creatingAccount) {
      context.push(AppRoutes.verifyEmail, extra: _emailController.text.trim());
    } else {
      final role = ref.read(authProvider).value?.user?.role;
      final destination = role == 'ADMIN'
          ? AppRoutes.dashboard
          : widget.completeProfileAfterLogin
          ? AppRoutes.createProfile
          : AppRoutes.jobs;
      context.go(destination);
    }
  }

  Future<void> _enterOfflinePreview() async {
    await ref.read(authProvider.notifier).enterGuestPreview();
    if (mounted) {
      context.go(AppRoutes.dashboard);
    }
  }

  Future<void> _openApiConfigDialog() async {
    final settings = ref.read(appSettingsProvider);
    final controller = TextEditingController(text: settings.apiBaseUrl);
    final updated = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('API Server Endpoint'),
        content: SizedBox(
          width: 400,
          child: TextField(
            controller: controller,
            decoration: InputDecoration(
              labelText: 'Backend Base URL',
              hintText: AppConstants.defaultApiBaseUrl,
              prefixIcon: Icon(Icons.link_rounded),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
            child: const Text('Save Endpoint'),
          ),
        ],
      ),
    );

    if (updated != null && updated.isNotEmpty) {
      try {
        await ref.read(appSettingsProvider.notifier).setApiBaseUrl(updated);
      } on FormatException catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(error.message)));
        }
        return;
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('API endpoint updated to $updated')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final visibleErrorMessage =
        _errorMessage ??
        (authState.hasError
            ? 'Unable to restore your session: ${authState.error}'
            : null);
    final isLockedOut = _lockoutRemainingSeconds > 0;
    final isWide = !Responsive.isMobile(context);

    final formContent = Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: isWide ? 40 : 20,
          vertical: 28,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!isWide) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        gradient: AppColors.primaryGradient,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.auto_awesome_rounded,
                        color: AppColors.white,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      AppConstants.appName,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryText,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
              ],
              AppCard(
                padding: const EdgeInsets.all(28),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _isSignUp
                                      ? 'Create your account'
                                      : 'Welcome back',
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineMedium,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _isSignUp
                                      ? 'Create your profile and start exploring job opportunities.'
                                      : 'Continue your job search and manage your applications.',
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Configure API Endpoint',
                            onPressed: _openApiConfigDialog,
                            icon: const Icon(
                              Icons.tune_rounded,
                              color: AppColors.secondaryText,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Mode Switcher Pill
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: _ModeTabButton(
                                label: 'Login',
                                selected: !_isSignUp,
                                onTap: () => setState(() {
                                  _isSignUp = false;
                                  _errorMessage = null;
                                }),
                              ),
                            ),
                            Expanded(
                              child: _ModeTabButton(
                                label: 'Sign Up',
                                selected: _isSignUp,
                                onTap: () => setState(() {
                                  _isSignUp = true;
                                  _errorMessage = null;
                                }),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      if (_isSignUp) ...[
                        TextFormField(
                          controller: _nameController,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Full Name',
                            hintText: 'Enter your full name',
                            prefixIcon: Icon(Icons.person_outline_rounded),
                          ),
                          validator: (value) {
                            if (!_isSignUp) return null;
                            if ((value?.trim() ?? '').length < 2) {
                              return 'Please enter your full name';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                      ],

                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Email Address',
                          hintText: 'you@domain.com',
                          prefixIcon: Icon(Icons.email_outlined),
                        ),
                        validator: (value) {
                          final v = value?.trim() ?? '';
                          if (v.isEmpty) return 'Email address is required';
                          if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                              .hasMatch(v)) {
                            return 'Enter a valid email address';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),

                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        textInputAction: _isSignUp
                            ? TextInputAction.next
                            : TextInputAction.done,
                        onFieldSubmitted: (_) {
                          if (!_isSignUp) _submitForm();
                        },
                        decoration: InputDecoration(
                          labelText: 'Password',
                          hintText: 'Minimum 8 characters',
                          prefixIcon: const Icon(Icons.lock_outline_rounded),
                          suffixIcon: IconButton(
                            tooltip: _obscurePassword
                                ? 'Show password'
                                : 'Hide password',
                            onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                          ),
                        ),
                        validator: (value) {
                          final v = value ?? '';
                          if (v.isEmpty) return 'Password is required';
                          if (v.length < 8) {
                            return 'Password must be at least 8 characters';
                          }
                          return null;
                        },
                      ),

                      if (_isSignUp) ...[
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _confirmPasswordController,
                          obscureText: _obscureConfirm,
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => _submitForm(),
                          decoration: InputDecoration(
                            labelText: 'Confirm Password',
                            prefixIcon: const Icon(Icons.lock_reset_rounded),
                            suffixIcon: IconButton(
                              tooltip: _obscureConfirm
                                  ? 'Show password'
                                  : 'Hide password',
                              onPressed: () => setState(
                                () => _obscureConfirm = !_obscureConfirm,
                              ),
                              icon: Icon(
                                _obscureConfirm
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                            ),
                          ),
                          validator: (value) {
                            if (!_isSignUp) return null;
                            if (value != _passwordController.text) {
                              return 'Passwords do not match';
                            }
                            return null;
                          },
                        ),
                      ],

                      if (!_isSignUp)
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: _isSubmitting
                                ? null
                                : () => context.push(
                                    AppRoutes.forgotPassword,
                                    extra: _emailController.text.trim(),
                                  ),
                            child: const Text('Forgot password?'),
                          ),
                        )
                      else
                        const SizedBox(height: 18),

                      if (visibleErrorMessage != null || isLockedOut) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          margin: const EdgeInsets.only(bottom: 14),
                          decoration: BoxDecoration(
                            color: isLockedOut
                                ? AppColors.warningSurface
                                : AppColors.errorSurface,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                isLockedOut
                                    ? Icons.lock_clock_outlined
                                    : Icons.error_outline_rounded,
                                color: isLockedOut
                                    ? AppColors.warning
                                    : AppColors.error,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  isLockedOut
                                      ? '${visibleErrorMessage ?? 'Too many attempts.'} Try again in ${_lockoutRemainingSeconds}s.'
                                      : visibleErrorMessage!,
                                  style: TextStyle(
                                    color: isLockedOut
                                        ? AppColors.warning
                                        : AppColors.error,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      FilledButton(
                        onPressed: (_isSubmitting || isLockedOut)
                            ? null
                            : _submitForm,
                        child: _isSubmitting
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: AppColors.white,
                                ),
                              )
                            : Text(
                                isLockedOut
                                    ? 'Locked (${_lockoutRemainingSeconds}s)'
                                    : _isSignUp
                                    ? 'Create Account'
                                    : 'Sign In to Portal',
                              ),
                      ),
                      const SizedBox(height: 16),

                      Row(
                        children: [
                          const Expanded(child: Divider()),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Text(
                              'or continue with',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                          const Expanded(child: Divider()),
                        ],
                      ),
                      const SizedBox(height: 16),

                      OutlinedButton.icon(
                        onPressed: null,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primaryText,
                          side: const BorderSide(color: AppColors.border),
                          backgroundColor: AppColors.white,
                        ),
                        icon: Container(
                          width: 20,
                          height: 20,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: AppColors.lightGreen,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'G',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: AppColors.darkGreen,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        label: Text('Google sign-in unavailable'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              TextButton.icon(
                onPressed: _isSubmitting ? null : _enterOfflinePreview,
                icon: const Icon(Icons.explore_outlined, size: 18),
                label: const Text(
                  'Explore Portal Workspace Without Signing In',
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (!isWide) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(child: formContent),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Row(
        children: [
          const Expanded(flex: 5, child: AuthBrandPanel()),
          Expanded(flex: 6, child: formContent),
        ],
      ),
    );
  }
}

class _ModeTabButton extends StatelessWidget {
  const _ModeTabButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
          boxShadow: selected
              ? const [
                  BoxShadow(
                    color: Color(0x0D142B3D),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? AppColors.primaryGreen : AppColors.secondaryText,
          ),
        ),
      ),
    );
  }
}
