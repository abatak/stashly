import 'package:flutter/material.dart';

import 'app_theme.dart';

/// Slightly heavier titles and tighter large type for a calmer hierarchy.
///
/// On iOS the Material letter spacing (tuned for Roboto) makes San
/// Francisco look loose, so it is reset to the system default.
TextTheme refineTextTheme(TextTheme textTheme, {required bool cupertino}) {
  const normal = TextStyle(letterSpacing: 0);
  final base = cupertino
      ? textTheme.merge(
          const TextTheme(
            displayLarge: normal,
            displayMedium: normal,
            displaySmall: normal,
            headlineLarge: normal,
            headlineMedium: normal,
            headlineSmall: normal,
            titleLarge: normal,
            titleMedium: normal,
            titleSmall: normal,
            bodyLarge: normal,
            bodyMedium: normal,
            bodySmall: normal,
            labelLarge: normal,
            labelMedium: normal,
            labelSmall: normal,
          ),
        )
      : textTheme;
  // Headings use Plus Jakarta Sans; body text stays the system font.
  // Scripts it lacks (Cyrillic, Japanese, Chinese) fall back per glyph.
  TextStyle? display(TextStyle? style, FontWeight weight, double tracking) =>
      style?.copyWith(
        fontFamily: AppTheme.displayFont,
        fontWeight: weight,
        letterSpacing: tracking,
      );
  return base.copyWith(
    displayLarge: display(base.displayLarge, FontWeight.w800, -1),
    displayMedium: display(base.displayMedium, FontWeight.w800, -0.8),
    displaySmall: display(base.displaySmall, FontWeight.w800, -0.6),
    headlineLarge: display(base.headlineLarge, FontWeight.w800, -0.6),
    headlineMedium: display(base.headlineMedium, FontWeight.w800, -0.56),
    headlineSmall: display(base.headlineSmall, FontWeight.w800, -0.3),
    titleLarge: display(base.titleLarge, FontWeight.w700, -0.2),
    titleMedium: display(base.titleMedium, FontWeight.w700, 0),
    titleSmall: base.titleSmall?.copyWith(fontWeight: FontWeight.w600),
    labelLarge: base.labelLarge?.copyWith(fontWeight: FontWeight.w600),
    labelMedium: base.labelMedium?.copyWith(fontWeight: FontWeight.w600),
    bodyLarge: base.bodyLarge?.copyWith(height: 1.4),
    bodyMedium: base.bodyMedium?.copyWith(height: 1.4),
  );
}
