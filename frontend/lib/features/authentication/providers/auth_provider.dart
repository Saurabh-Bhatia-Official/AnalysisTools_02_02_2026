import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/api_exception.dart';
import '../../../models/auth_session.dart';
import '../../../repositories/repositories_provider.dart';

/// Holds a temporary client-side lockout deadline after an HTTP 429 response.
class AuthLockoutNotifier extends Notifier<DateTime?> {
  @override
  DateTime? build() => null;

  void setUntil(DateTime? deadline) => state = deadline;
  void clear() => state = null;
}

final authLockoutUntilProvider =
    NotifierProvider<AuthLockoutNotifier, DateTime?>(AuthLockoutNotifier.new);

/// Manages authentication state, sign-in, sign-up, guest preview, and logout.
class AuthNotifier extends AsyncNotifier<AuthSession> {
  @override
  Future<AuthSession> build() {
    ref.listen<int>(sessionExpirationProvider, (previous, next) {
      if (previous != null && next != previous) {
        state = const AsyncValue.data(AuthSession());
      }
    });
    return ref.read(authRepositoryProvider).restoreSession();
  }

  Future<String?> login({
    required String email,
    required String password,
  }) async {
    final activeLockout = ref.read(authLockoutUntilProvider);
    if (activeLockout != null && activeLockout.isAfter(DateTime.now())) {
      final remaining = activeLockout.difference(DateTime.now()).inSeconds + 1;
      return 'Too many attempts. Please wait $remaining seconds before trying again.';
    }

    state = const AsyncValue.loading();
    try {
      final session = await ref
          .read(authRepositoryProvider)
          .login(email: email, password: password);
      ref.read(authLockoutUntilProvider.notifier).clear();
      state = AsyncValue.data(session);
      return null;
    } on ApiException catch (e) {
      if (e.isRateLimited) {
        final cooldownSeconds = (e.retryAfterSeconds ?? 30).clamp(5, 900);
        ref
            .read(authLockoutUntilProvider.notifier)
            .setUntil(DateTime.now().add(Duration(seconds: cooldownSeconds)));
      }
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
      await ref
          .read(authRepositoryProvider)
          .register(fullName: fullName, email: email, password: password);
      ref.read(authLockoutUntilProvider.notifier).clear();
      state = const AsyncValue.data(AuthSession());
      return null;
    } on ApiException catch (e) {
      if (e.isRateLimited) {
        final cooldownSeconds = (e.retryAfterSeconds ?? 30).clamp(5, 900);
        ref
            .read(authLockoutUntilProvider.notifier)
            .setUntil(DateTime.now().add(Duration(seconds: cooldownSeconds)));
      }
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
    ref.read(authLockoutUntilProvider.notifier).clear();
    state = const AsyncValue.data(AuthSession(isGuestPreview: true));
  }

  Future<void> logout() async {
    // Best-effort device push token removal before invalidating the session.
    try {
      await ref.read(pushRegistrationServiceProvider).unregisterCurrentDevice();
    } catch (_) {
      // Logout must still succeed if push is unavailable or unconfigured.
    }
    await ref.read(authRepositoryProvider).logout();
    ref.read(authLockoutUntilProvider.notifier).clear();
    state = const AsyncValue.data(AuthSession());
  }
}

final authProvider = AsyncNotifierProvider<AuthNotifier, AuthSession>(
  AuthNotifier.new,
);
