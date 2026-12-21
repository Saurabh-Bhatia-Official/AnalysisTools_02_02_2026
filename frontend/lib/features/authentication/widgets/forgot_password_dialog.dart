import 'package:flutter/material.dart';

/// Explains why password reset is unavailable until email delivery is configured.
class ForgotPasswordDialog extends StatelessWidget {
  const ForgotPasswordDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Reset Password'),
      content: const Text(
        'Password reset is unavailable because email delivery is not configured. '
        'Contact support for account recovery.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
    );
  }
}
