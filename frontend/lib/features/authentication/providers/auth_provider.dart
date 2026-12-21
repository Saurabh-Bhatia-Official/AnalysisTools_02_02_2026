import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/api_exception.dart';
import '../../../models/auth_session.dart';
import '../../../repositories/repositories_provider.dart';

/// Manages authentication state, sign-in, sign-up, guest preview, and logout.
class AuthNotifier extends AsyncNotifier<AuthSession> {
  @override
  Future<AuthSession> build() =>
      ref.read(authRepositoryProvider).restoreSession();

  Future<String?> login({
    required String email,
    required String password,
  }) async {
    state = const AsyncValue.loading();
    try {
      final session = await ref
          .read(authRepositoryProvider)
          .login(email: email, password: password);
      state = AsyncValue.data(session);
      return null;
    } on ApiException catch (e) {
      state = const AsyncValue.data(AuthSession());
      return e.message;
    } on FormatException catch (e) {
      state = const AsyncValue.data(AuthSession());
      return 'Invalid authentication response from server: ${e.message}';
    } catch (e) {
      state = const AsyncValue.data(AuthSession());
      return e.toString();
    }
  }

  Future<String?> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    state = const AsyncValue.loading();
    try {
      final session = await ref
          .read(authRepositoryProvider)
          .register(fullName: fullName, email: email, password: password);
      state = AsyncValue.data(session);
      return null;
    } on ApiException catch (e) {
      state = const AsyncValue.data(AuthSession());
      return e.message;
    } on FormatException catch (e) {
      state = const AsyncValue.data(AuthSession());
      return 'Invalid authentication response from server: ${e.message}';
    } catch (e) {
      state = const AsyncValue.data(AuthSession());
      return e.toString();
    }
  }

  Future<void> enterGuestPreview() async {
    await ref.read(authRepositoryProvider).enterGuestPreview();
    state = const AsyncValue.data(AuthSession(isGuestPreview: true));
  }

  Future<void> logout() async {
    await ref.read(authRepositoryProvider).logout();
    state = const AsyncValue.data(AuthSession());
  }
}

final authProvider = AsyncNotifierProvider<AuthNotifier, AuthSession>(
  AuthNotifier.new,
);
