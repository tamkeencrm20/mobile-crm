import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/auth_store.dart';
import '../../models/user.dart';

/// Where the app is, as far as identity goes.
enum AuthStatus {
  /// Reading the stored session. The first frame waits on this so a relaunch
  /// does not flash the sign-in screen at someone who is already signed in.
  starting,
  signedOut,
  signedIn,
}

class AuthState {
  const AuthState({this.status = AuthStatus.starting, this.user, this.expired = false});

  final AuthStatus status;
  final User? user;

  /// The session ended on its own rather than by the person signing out, so
  /// the sign-in screen can say why instead of appearing unexplained.
  final bool expired;

  AuthState copyWith({AuthStatus? status, User? user, bool? expired, bool clearUser = false}) =>
      AuthState(
        status: status ?? this.status,
        user: clearUser ? null : (user ?? this.user),
        expired: expired ?? this.expired,
      );
}

final authStoreProvider = Provider<AuthStore>((ref) => AuthStore());

final apiClientProvider = Provider<ApiClient>((ref) {
  final client = ApiClient(store: ref.watch(authStoreProvider));
  // A refresh that fails for good has to reach the UI, not just clear storage.
  client.onSessionLost = () => ref.read(authControllerProvider.notifier).onSessionLost();
  return client;
});

final authControllerProvider =
    NotifierProvider<AuthController, AuthState>(AuthController.new);

class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() {
    // Deliberately not awaited: build() cannot be async, and the UI shows the
    // starting state until restore() lands.
    Future.microtask(restore);
    return const AuthState();
  }

  AuthStore get _store => ref.read(authStoreProvider);
  ApiClient get _api => ref.read(apiClientProvider);

  /// Re-establish a stored session, and confirm it with the server.
  ///
  /// A stored token is not proof: it may have been revoked, the account
  /// deactivated, or the role changed since. Asking /auth/me once at startup
  /// costs one request and avoids an app that looks signed in and fails on
  /// every screen.
  Future<void> restore() async {
    final stored = await _store.load();
    if (stored == null) {
      state = const AuthState(status: AuthStatus.signedOut);
      return;
    }

    // Show the stored user immediately; correct it when the server answers.
    state = AuthState(status: AuthStatus.signedIn, user: stored.user);

    try {
      final fresh = await _api.get<Map<String, dynamic>>('/auth/me');
      final user = User.fromJson(fresh);
      await _store.save(stored.copyWith(user: user));
      state = state.copyWith(user: user);
    } on ApiException catch (err) {
      // Offline is not signed out. Dropping the session because a lift has no
      // signal would make the app unusable exactly where it is needed most.
      if (err.isNetwork) return;
      await _store.clear();
      state = const AuthState(status: AuthStatus.signedOut);
    }
  }

  Future<void> signIn(String email, String password) async {
    final data = await _api.post<Map<String, dynamic>>(
      '/auth/login',
      body: {'email': email.trim(), 'password': password},
    );

    final session = Session(
      accessToken: data['accessToken'] as String,
      refreshToken: data['refreshToken'] as String,
      user: User.fromJson(data['user'] as Map<String, dynamic>),
    );
    await _store.save(session);
    state = AuthState(status: AuthStatus.signedIn, user: session.user);
  }

  Future<void> signOut() async {
    final refresh = _store.current?.refreshToken;
    // Clear locally first. If the network call hangs, the person is still out
    // of the app on this device, which is what they asked for.
    await _store.clear();
    state = const AuthState(status: AuthStatus.signedOut);

    if (refresh != null) {
      try {
        await _api.post<dynamic>('/auth/logout', body: {'refreshToken': refresh});
      } on ApiException {
        // The token expires on its own; nothing here is worth a visible error.
      }
    }
  }

  /// Called by the API client when refreshing has failed for good.
  void onSessionLost() {
    state = const AuthState(status: AuthStatus.signedOut, expired: true);
  }

  void acknowledgeExpiry() => state = state.copyWith(expired: false);
}
