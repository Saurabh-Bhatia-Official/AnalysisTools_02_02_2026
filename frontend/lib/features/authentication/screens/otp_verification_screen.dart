import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/app_routes.dart';
import '../../../repositories/repositories_provider.dart';

class OtpVerificationScreen extends ConsumerStatefulWidget {
  const OtpVerificationScreen({
    super.key,
    required this.email,
    required this.isPasswordReset,
  });

  final String email;
  final bool isPasswordReset;

  @override
  ConsumerState<OtpVerificationScreen> createState() =>
      _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends ConsumerState<OtpVerificationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _otpController = TextEditingController();
  Timer? _timer;
  int _resendCountdown = 60;
  bool _isVerifying = false;
  bool _isResending = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _otpController.dispose();
    super.dispose();
  }

  void _startCountdown() {
    _timer?.cancel();
    setState(() => _resendCountdown = 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
      } else if (_resendCountdown <= 1) {
        timer.cancel();
        setState(() => _resendCountdown = 0);
      } else {
        setState(() => _resendCountdown--);
      }
    });
  }

  Future<void> _verify() async {
    if (_isVerifying || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _isVerifying = true;
      _errorMessage = null;
    });
    try {
      final repository = ref.read(authRepositoryProvider);
      if (widget.isPasswordReset) {
        final resetToken = await repository.verifyPasswordResetOtp(
          email: widget.email,
          otp: _otpController.text,
        );
        if (mounted) context.push(AppRoutes.newPassword, extra: resetToken);
      } else {
        await repository.verifyEmail(
          email: widget.email,
          otp: _otpController.text,
        );
        if (mounted) {
          context.go('${AppRoutes.auth}?verified=true&completeProfile=true');
        }
      }
    } catch (error) {
      if (mounted) setState(() => _errorMessage = error.toString());
    } finally {
      if (mounted) setState(() => _isVerifying = false);
    }
  }

  Future<void> _resend() async {
    if (_resendCountdown > 0 || _isResending || _isVerifying) return;
    setState(() {
      _isResending = true;
      _errorMessage = null;
    });
    try {
      final repository = ref.read(authRepositoryProvider);
      if (widget.isPasswordReset) {
        await repository.resendPasswordResetOtp(email: widget.email);
      } else {
        await repository.resendVerificationOtp(email: widget.email);
      }
      if (mounted) {
        _otpController.clear();
        _startCountdown();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('A new code has been requested.')),
        );
      }
    } catch (error) {
      if (mounted) setState(() => _errorMessage = error.toString());
    } finally {
      if (mounted) setState(() => _isResending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isReset = widget.isPasswordReset;
    return Scaffold(
      appBar: AppBar(title: Text(isReset ? 'Reset code' : 'Verify email')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Icon(
                        isReset
                            ? Icons.password_rounded
                            : Icons.mark_email_read_outlined,
                        size: 42,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        isReset
                            ? 'Enter your recovery code'
                            : 'Check your inbox',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        isReset
                            ? 'If a code was sent to ${widget.email}, enter it below.'
                            : 'We sent a 6-digit code to ${widget.email}.',
                      ),
                      const SizedBox(height: 22),
                      TextFormField(
                        controller: _otpController,
                        autofocus: true,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.done,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(6),
                        ],
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 24,
                          letterSpacing: 10,
                          fontWeight: FontWeight.w700,
                        ),
                        decoration: const InputDecoration(
                          labelText: '6-digit code',
                          hintText: '000000',
                        ),
                        validator: (value) => value?.trim().length == 6
                            ? null
                            : 'Enter the 6-digit code',
                        onFieldSubmitted: (_) => _verify(),
                      ),
                      if (_errorMessage != null) ...[
                        const SizedBox(height: 14),
                        Text(
                          _errorMessage!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      FilledButton(
                        onPressed: _isVerifying || _isResending
                            ? null
                            : _verify,
                        child: _isVerifying
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(isReset ? 'Verify code' : 'Verify email'),
                      ),
                      const SizedBox(height: 10),
                      TextButton(
                        onPressed: _resendCountdown == 0 && !_isResending
                            ? _resend
                            : null,
                        child: _isResending
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(
                                _resendCountdown == 0
                                    ? 'Resend code'
                                    : 'Resend code in ${_resendCountdown}s',
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
