import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';

/// The app's strings, read from the same JSON files the website ships.
///
/// Keys are dotted paths into the nested bundle — `leads.newLead` — exactly
/// as the web app writes them, so a string can be moved between the two
/// products by copying the key. Interpolation uses the same `{{name}}` form.
class Translations {
  Translations._(this.locale, this._flat);

  final Locale locale;
  final Map<String, String> _flat;

  bool get isRtl => locale.languageCode == 'ar';

  static const supported = [Locale('ar'), Locale('en')];

  static Future<Translations> load(Locale locale) async {
    final raw = await rootBundle.loadString('assets/i18n/${locale.languageCode}.json');
    final tree = json.decode(raw) as Map<String, dynamic>;

    // Flattened once at load. Walking the nested map on every lookup would
    // mean splitting and descending for each of the hundreds of strings a
    // list screen draws per rebuild.
    final flat = <String, String>{};
    void walk(Map<String, dynamic> node, String prefix) {
      node.forEach((key, value) {
        final path = prefix.isEmpty ? key : '$prefix.$key';
        if (value is Map<String, dynamic>) {
          walk(value, path);
        } else {
          flat[path] = value.toString();
        }
      });
    }

    walk(tree, '');
    return Translations._(locale, flat);
  }

  /// Look up a key, filling `{{placeholders}}` from [args].
  ///
  /// A missing key returns the key itself rather than an empty string or a
  /// crash: a visibly wrong label on screen gets reported and fixed, while a
  /// blank one is mistaken for a design choice and survives for months.
  String t(String key, [Map<String, Object?>? args]) {
    var value = _flat[key];
    if (value == null) {
      assert(() {
        debugPrint('Missing translation: $key (${locale.languageCode})');
        return true;
      }());
      return key;
    }

    if (args != null) {
      args.forEach((name, arg) {
        value = value!.replaceAll('{{$name}}', '${arg ?? ''}');
      });
    }
    return value!;
  }

  static Translations of(BuildContext context) =>
      Localizations.of<Translations>(context, Translations)!;
}

/// Wires [Translations] into Flutter's localisation machinery.
class TranslationsDelegate extends LocalizationsDelegate<Translations> {
  const TranslationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      Translations.supported.any((l) => l.languageCode == locale.languageCode);

  @override
  Future<Translations> load(Locale locale) => Translations.load(locale);

  @override
  bool shouldReload(TranslationsDelegate old) => false;
}

/// `context.t('leads.newLead')` — short enough to use everywhere, which is
/// the point: a lookup that is awkward to write invites hard-coded strings.
extension TranslateX on BuildContext {
  String t(String key, [Map<String, Object?>? args]) => Translations.of(this).t(key, args);
}
