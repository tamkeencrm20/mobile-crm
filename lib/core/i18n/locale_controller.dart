import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The chosen language, remembered between launches.
///
/// Arabic is the default rather than the phone's locale: this is an Arabic
/// workplace, and a new hire whose phone happens to be in English should not
/// meet a different app from the colleague sitting beside them. Anyone who
/// prefers English picks it once and it sticks.
///
/// Stored in plain preferences, not the keystore — a language choice is not
/// a secret, and keeping it out of secure storage means reading it cannot
/// fail the way a reset keystore can.
final localeControllerProvider =
    NotifierProvider<LocaleController, Locale>(LocaleController.new);

class LocaleController extends Notifier<Locale> {
  static const _key = 'tamkeen.locale';

  @override
  Locale build() {
    Future.microtask(_restore);
    return const Locale('ar');
  }

  Future<void> _restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final code = prefs.getString(_key);
      if (code != null && code != state.languageCode) state = Locale(code);
    } catch (_) {
      // Keep the default; a missing preference is not worth surfacing.
    }
  }

  Future<void> set(Locale locale) async {
    state = locale;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, locale.languageCode);
    } catch (_) {
      // The choice holds for this run even if it cannot be written.
    }
  }
}
