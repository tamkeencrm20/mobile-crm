import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tamkeen_crm/core/api/api_client.dart';
import 'package:tamkeen_crm/core/api/auth_store.dart';
import 'package:tamkeen_crm/features/auth/auth_controller.dart';
import 'package:tamkeen_crm/main.dart';
import 'package:tamkeen_crm/models/user.dart';

/// A store that answers from memory.
///
/// The real one talks to the platform keystore, which does not exist under
/// `flutter test` — every read would throw and every session look absent.
class _FakeStore extends AuthStore {
  _FakeStore(this._session);

  Session? _session;

  @override
  Session? get current => _session;

  @override
  Future<Session?> load() async => _session;

  @override
  Future<void> save(Session session) async => _session = session;

  @override
  Future<void> clear() async => _session = null;
}

/// Answers HTTP from a table instead of the network.
///
/// Without this the tests reach for the real API: slow when it answers, and
/// a twenty-second timeout when it does not, with the result depending on
/// whoever runs them being online. A test that needs the internet is not
/// testing this app.
class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.user);

  final User user;

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? _, Future<void>? __) async {
    if (options.path.endsWith('/auth/me')) {
      return ResponseBody.fromString(
        json.encode({
          'success': true,
          'data': {
            '_id': user.id,
            'name': user.name,
            'email': user.email,
            'role': user.role.wire,
          },
        }),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    return ResponseBody.fromString('{"success":false}', 404);
  }

  @override
  void close({bool force = false}) {}
}

Future<void> _pumpApp(WidgetTester tester, {Session? session}) async {
  final store = _FakeStore(session);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authStoreProvider.overrideWithValue(store),
        if (session != null)
          apiClientProvider.overrideWith(
            (ref) => ApiClient(
              store: store,
              dio: Dio()..httpClientAdapter = _FakeAdapter(session.user),
            ),
          ),
      ],
      child: const TamkeenApp(),
    ),
  );
  await tester.pumpAndSettle();
}

Session _sessionFor(Role role) => Session(
      accessToken: 'test-access',
      refreshToken: 'test-refresh',
      user: User(id: '1', name: 'Sales Agent رجب', email: 'r@x.com', role: role),
    );

void main() {
  testWidgets('with no stored session it shows sign-in, right-to-left', (tester) async {
    await _pumpApp(tester);

    // Arabic is the working language, so direction is settled once at the
    // root. Asserting it here means a later refactor cannot quietly flip the
    // whole product to left-to-right.
    expect(Directionality.of(tester.element(find.byType(Scaffold))), TextDirection.rtl);

    // Proves the bundle loaded: this string lives in the web app's own
    // ar.json, not anywhere in this project's source.
    expect(find.text('تسجيل الدخول'), findsWidgets);
  });

  testWidgets('a stored session goes straight to the app, not to sign-in', (tester) async {
    await _pumpApp(tester, session: _sessionFor(Role.agent));

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('تسجيل الدخول'), findsNothing);
  });

  testWidgets('an agent does not see the media buyer or reporting tabs', (tester) async {
    await _pumpApp(tester, session: _sessionFor(Role.agent));

    expect(find.text('المنصات الإعلانية'), findsNothing);
    expect(find.text('لوحة التحكم'), findsNothing);
    expect(find.text('العملاء المحتملون'), findsWidgets);
  });

  testWidgets('a media buyer sees platforms but not the personal queue', (tester) async {
    await _pumpApp(tester, session: _sessionFor(Role.mediaBuyer));

    expect(find.text('المنصات الإعلانية'), findsWidgets);
    // They own no leads, so a personal work queue would always be empty.
    expect(find.text('مهامي اليوم'), findsNothing);
  });

  testWidgets('an admin sees every tab', (tester) async {
    await _pumpApp(tester, session: _sessionFor(Role.admin));

    for (final label in ['مهامي اليوم', 'العملاء المحتملون', 'لوحة التحكم', 'المنصات الإعلانية']) {
      expect(find.text(label), findsWidgets, reason: 'an admin should see $label');
    }
  });

  testWidgets('the avatar skips the job title in the name', (tester) async {
    await _pumpApp(tester, session: _sessionFor(Role.agent));

    // "Sales Agent رجب" must initial as ر, not S — otherwise every agent's
    // avatar shows the same letter and the picture stops identifying anyone.
    expect(find.text('ر'), findsOneWidget);
    expect(find.text('S'), findsNothing);
  });
}
