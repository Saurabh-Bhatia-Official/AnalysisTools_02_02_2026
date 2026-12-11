import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/features/authentication/providers/auth_provider.dart';
import 'package:frontend/features/profile/screens/profile_setup_screen.dart';
import 'package:frontend/models/auth_session.dart';
import 'package:frontend/models/user_profile.dart';

class _StubAuthNotifier extends AuthNotifier {
  @override
  Future<AuthSession> build() async => AuthSession(
    token: 'test-token',
    user: const UserProfile(
      id: 'candidate-1',
      fullName: 'Alex Candidate',
      email: 'alex@example.com',
    ),
  );
}

void main() {
  testWidgets('renders profile setup and the three-step progress', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authProvider.overrideWith(_StubAuthNotifier.new)],
        child: const MaterialApp(home: ProfileSetupScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Create your profile'), findsOneWidget);
    expect(find.text('Account'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
    expect(find.text('Jobs'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is TextFormField &&
            widget.controller?.text == 'Alex Candidate',
      ),
      findsOneWidget,
    );
    expect(find.text('Save & view recommended jobs'), findsOneWidget);
  });
}
