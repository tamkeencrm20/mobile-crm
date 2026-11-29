// material_ui ships its own GlobalMaterialLocalizations now, and importing
// both unqualified makes the name ambiguous. The material_ui one is the
// current home, so flutter_localizations contributes only the other two.
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    hide GlobalCupertinoLocalizations, GlobalMaterialLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/i18n/locale_controller.dart';
import 'core/i18n/translations.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/auth_controller.dart';
import 'features/auth/login_screen.dart';
import 'features/shell/app_shell.dart';

void main() {
  runApp(const ProviderScope(child: TamkeenApp()));
}

class TamkeenApp extends ConsumerWidget {
  const TamkeenApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeControllerProvider);

    return MaterialApp(
      title: 'Tamkeen CRM',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(),

      locale: locale,
      supportedLocales: Translations.supported,
      localizationsDelegates: const [
        TranslationsDelegate(),
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],

      home: const _Root(),
    );
  }
}

/// Chooses between the sign-in screen and the app, from auth state alone.
///
/// No screen navigates to another by hand. A session can end from anywhere —
/// a refresh failing mid-request on any screen — and if each caller had to
/// remember to route back, one of them eventually would not, leaving someone
/// tapping a dead screen. Here there is a single rule and nowhere to forget.
class _Root extends ConsumerWidget {
  const _Root();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);

    return switch (auth.status) {
      AuthStatus.starting => const _Splash(),
      AuthStatus.signedOut => const LoginScreen(),
      AuthStatus.signedIn => const AppShell(),
    };
  }
}

/// Shown only while the stored session is being read — a moment on a warm
/// start, slightly longer on a cold one. Deliberately plain: a logo and a
/// spinner, not an animation that makes a fast start look slow.
class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset('assets/images/logo.png', height: 64),
            const SizedBox(height: 28),
            const SizedBox(
              height: 22,
              width: 22,
              child: CircularProgressIndicator(strokeWidth: 2.2),
            ),
          ],
        ),
      ),
    );
  }
}
