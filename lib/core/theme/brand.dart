import 'package:material_ui/material_ui.dart';

/// The Tamkeen palette, sampled from tamkeentraining.com and kept identical to
/// the web app's Tailwind scale so the two products are recognisably one.
///
/// Mirrors `client/tailwind.config.js` → `theme.extend.colors.brand`. When a
/// shade changes there it changes here; there is no build step linking them,
/// which is the price of two toolchains.
abstract final class Brand {
  static const shade50 = Color(0xFFEEF7F9);
  static const shade100 = Color(0xFFD3EBEF);
  static const shade200 = Color(0xFFA7D6DF);
  static const shade300 = Color(0xFF71BAC9);
  static const shade400 = Color(0xFF4499AD);
  static const shade500 = Color(0xFF36748B);

  /// The primary. Everything the eye should land on first wears this.
  static const primary = Color(0xFF006473);

  static const shade700 = Color(0xFF025360);
  static const shade800 = Color(0xFF06424C);
  static const shade900 = Color(0xFF08343C);

  // --- Neutrals, matching the slate scale the web app leans on -----------
  static const ink = Color(0xFF16242A);
  static const inkMuted = Color(0xFF5A7076);
  static const line = Color(0xFFD8E3E5);
  static const surface = Color(0xFFFFFFFF);
  static const canvas = Color(0xFFF7FAFA);

  // --- Status, same meanings as the pipeline badges on the web -----------
  static const success = Color(0xFF0A6450);
  static const successBg = Color(0xFFE9F3EE);
  static const warning = Color(0xFFA04402);
  static const warningBg = Color(0xFFFDF0E2);
  static const danger = Color(0xFF9C1F38);
  static const dangerBg = Color(0xFFFBE6EA);
}

/// Weight selection for the variable Cairo face.
///
/// The app ships one font file carrying every weight as an axis, so a bold
/// run has to ask for the real 700 design rather than let the engine smear a
/// 400 — synthetic bolding mangles Arabic letterforms, thickening the joins
/// until short words turn into blots at body size.
List<FontVariation> wght(double weight) => [FontVariation('wght', weight)];
