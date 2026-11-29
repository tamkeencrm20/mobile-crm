import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../models/user.dart';

/// One stored session: the two tokens and the person they belong to.
class Session {
  const Session({required this.accessToken, required this.refreshToken, required this.user});

  final String accessToken;
  final String refreshToken;
  final User user;

  Session copyWith({String? accessToken, String? refreshToken, User? user}) => Session(
        accessToken: accessToken ?? this.accessToken,
        refreshToken: refreshToken ?? this.refreshToken,
        user: user ?? this.user,
      );

  Map<String, dynamic> toJson() => {
        'accessToken': accessToken,
        'refreshToken': refreshToken,
        'user': {
          '_id': user.id,
          'name': user.name,
          'email': user.email,
          'role': user.role.wire,
          'phone': user.phone,
          'isAvailable': user.isAvailable,
          'locale': user.locale,
          if (user.branch != null)
            'branch': {
              '_id': user.branch!.id,
              'code': user.branch!.code,
              'name': {'ar': user.branch!.nameAr, 'en': user.branch!.nameEn},
            },
        },
      };

  static Session? fromJson(Map<String, dynamic> json) {
    final access = json['accessToken'] as String?;
    final refresh = json['refreshToken'] as String?;
    final user = json['user'];
    if (access == null || refresh == null || user is! Map<String, dynamic>) return null;
    return Session(accessToken: access, refreshToken: refresh, user: User.fromJson(user));
  }
}

/// Where the session lives between launches.
///
/// The platform keystore, not shared preferences: these are credentials, and
/// on a rooted or jailbroken phone — or simply one handed to a colleague —
/// plain preferences are a text file anyone can read. flutter_secure_storage
/// maps to the Keychain on iOS and EncryptedSharedPreferences on Android.
///
/// Reads are deliberately forgiving. Secure storage can throw on a device
/// whose keystore was reset by a system update or a restored backup, and the
/// right answer there is "no session, sign in again" rather than an app that
/// will not start.
class AuthStore {
  AuthStore({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
              iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
            );

  static const _key = 'tamkeen.session';

  final FlutterSecureStorage _storage;

  /// Kept in memory as well as on disk: every outgoing request reads the
  /// token, and going to the keystore each time would put a platform channel
  /// hop in front of every call.
  Session? _cached;

  Session? get current => _cached;

  Future<Session?> load() async {
    try {
      final raw = await _storage.read(key: _key);
      if (raw == null) return null;
      _cached = Session.fromJson(json.decode(raw) as Map<String, dynamic>);
      return _cached;
    } catch (_) {
      // Unreadable keystore, or a stored shape from an older version.
      await clear();
      return null;
    }
  }

  Future<void> save(Session session) async {
    _cached = session;
    try {
      await _storage.write(key: _key, value: json.encode(session.toJson()));
    } catch (_) {
      // The session still works for this run; it just will not survive a
      // restart. Failing the sign-in over that would be worse.
    }
  }

  Future<void> clear() async {
    _cached = null;
    try {
      await _storage.delete(key: _key);
    } catch (_) {
      /* nothing left to do */
    }
  }
}
