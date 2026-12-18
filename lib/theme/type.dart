import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'tokens.dart';

/// Typography helpers matching the mockups. All return a plain [TextStyle].
///
///   Text('MADRID', style: AppType.display(26))               // Anton
///   Text('PASO 2 DE 6', style: AppType.mono(10, spacing: 2)) // Share Tech Mono
///   Text('países,', style: AppType.serif(28))                // Instrument Serif
///   Text('Italic', style: AppType.serif(17, italic: true))
///   Text('GUARDAR', style: AppType.label(14, spacing: 1.5))  // Archivo Narrow 700
///   Text('Dear diary', style: AppType.typed(16))             // Special Elite
///   Text('Body copy', style: AppType.body(16))               // Archivo Narrow 600
class AppType {
  AppType._();

  /// Anton: big numerals / titles / stamp city names. Mock: 150 hero numeral,
  /// 34-36 page title, 22 app-bar title (spacing 2), 15 month chips, 26 stamp.
  static TextStyle display(double size,
          {Color color = AppColors.ink, double spacing = 0.5, double height = 1.0}) =>
      GoogleFonts.anton(
          fontSize: size,
          color: color,
          letterSpacing: spacing,
          height: height,
          fontWeight: FontWeight.w400);

  /// Archivo Narrow, bold, letter-spaced: buttons, UI labels, chips.
  static TextStyle label(double size,
          {Color color = AppColors.ink,
          double spacing = 1.5,
          FontWeight weight = FontWeight.w700,
          double height = 1.15}) =>
      GoogleFonts.archivoNarrow(
          fontSize: size,
          color: color,
          letterSpacing: spacing,
          fontWeight: weight,
          height: height);

  /// Archivo Narrow body text (inputs 16-17, chips 13).
  static TextStyle body(double size,
          {Color color = AppColors.ink,
          FontWeight weight = FontWeight.w600,
          double height = 1.3}) =>
      GoogleFonts.archivoNarrow(
          fontSize: size, color: color, fontWeight: weight, height: height);

  /// Instrument Serif editorial text (17-28 in mocks); `italic` for emphasis.
  static TextStyle serif(double size,
          {Color color = AppColors.ink, bool italic = false, double height = 1.2}) =>
      GoogleFonts.instrumentSerif(
          fontSize: size,
          color: color,
          height: height,
          fontStyle: italic ? FontStyle.italic : FontStyle.normal);

  /// Share Tech Mono: tiny caps labels (9-11), MRZ, stamp dates.
  static TextStyle mono(double size,
          {Color color = AppColors.ink, double spacing = 1.5, double height = 1.15}) =>
      GoogleFonts.shareTechMono(
          fontSize: size, color: color, letterSpacing: spacing, height: height);

  /// Special Elite typewriter text (notes, MRZ-like lines).
  static TextStyle typed(double size,
          {Color color = AppColors.ink, double height = 1.25}) =>
      GoogleFonts.specialElite(fontSize: size, color: color, height: height);

  /// Preloads every font family used so first paint has no FOUT.
  static Future<void> preload() async {
    display(14);
    label(14);
    body(14);
    serif(14);
    serif(14, italic: true);
    mono(10);
    typed(14);
    await GoogleFonts.pendingFonts();
  }
}
