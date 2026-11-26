import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart' show rootBundle;

import 'core/theme/brand.dart';

/// Phase 0 entry point.
///
/// Deliberately small, and deliberately not empty: it loads the real
/// translation bundle, draws the real logo and sets the real direction, so
/// building it proves the parts that silently fail later — assets resolving,
/// the variable font rendering Arabic, and the whole tree laying out
/// right-to-left. A hello-world would have proved only that Gradle runs.
void main() {
  runApp(const TamkeenApp());
}

class TamkeenApp extends StatelessWidget {
  const TamkeenApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tamkeen CRM',
      debugShowCheckedModeBanner: false,
      theme: _theme(),
      // Arabic is the working language, so the whole tree is right-to-left by
      // default rather than flipped per screen. Phase 1 replaces this with a
      // locale the user can change, but the direction is decided once, here,
      // for the same reason the web app sets dir on <html>.
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child!,
      ),
      home: const _StartupCheck(),
    );
  }

  ThemeData _theme() {
    final base = ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: Brand.primary,
        primary: Brand.primary,
        surface: Brand.surface,
      ),
      scaffoldBackgroundColor: Brand.canvas,
      useMaterial3: true,
    );

    return base.copyWith(
      textTheme: base.textTheme.apply(fontFamily: 'Cairo').copyWith(
            bodyMedium: TextStyle(
              fontFamily: 'Cairo',
              fontVariations: wght(400),
              color: Brand.ink,
            ),
          ),
    );
  }
}

/// Reads the translation bundle and reports what it found.
///
/// This screen exists only for Phase 0 and is replaced by the sign-in screen
/// in Phase 1. Its job is to fail loudly here, on a developer's machine,
/// rather than silently on a salesperson's phone.
class _StartupCheck extends StatefulWidget {
  const _StartupCheck();

  @override
  State<_StartupCheck> createState() => _StartupCheckState();
}

class _StartupCheckState extends State<_StartupCheck> {
  String? _appName;
  int? _keyCount;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final raw = await rootBundle.loadString('assets/i18n/ar.json');
      final map = json.decode(raw) as Map<String, dynamic>;

      var count = 0;
      void walk(Map<String, dynamic> node) {
        for (final value in node.values) {
          if (value is Map<String, dynamic>) {
            walk(value);
          } else {
            count += 1;
          }
        }
      }

      walk(map);

      if (!mounted) return;
      setState(() {
        _appName = (map['app'] as Map<String, dynamic>?)?['name'] as String? ?? 'تمكين';
        _keyCount = count;
      });
    } catch (err) {
      if (!mounted) return;
      setState(() => _error = err);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset('assets/images/logo.png', height: 72),
              const SizedBox(height: 24),
              Text(
                _appName ?? '…',
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 22,
                  color: Brand.primary,
                ).copyWith(fontVariations: wght(700)),
              ),
              const SizedBox(height: 8),
              if (_error != null)
                Text(
                  'تعذّر تحميل ملف الترجمة: $_error',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontFamily: 'Cairo', color: Brand.danger),
                )
              else
                Text(
                  _keyCount == null
                      ? 'جارٍ التحميل…'
                      : 'الأساس جاهز — $_keyCount مفتاح ترجمة',
                  style: const TextStyle(fontFamily: 'Cairo', color: Brand.inkMuted),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
