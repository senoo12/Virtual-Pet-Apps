import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Warna dan gaya dari desain Mochi.
class C {
  static const bg = Color(0xFFF4F1FB);
  static const ink = Color(0xFF231C3D);
  static const sub = Color(0xFF4A4266);
  static const muted = Color(0xFF5E5677);
  static const primary = Color(0xFF5B3FD6);
  static const primaryDark = Color(0xFF3E27A8);
  static const lav = Color(0xFFE6E0F7);
  static const lavDeep = Color(0xFFE0D9F2);
  static const track = Color(0xFFEEEAF7);
  static const white = Color(0xFFFFFFFF);
  static const violet = Color(0xFF7A5AF8);
  static const teal = Color(0xFF2A9D8F);
  static const rose = Color(0xFFD9467A);
  static const orange = Color(0xFFE8613C);
  static const gold = Color(0xFFF2B33D);
  static const danger = Color(0xFFB3261E);
  static const dangerBar = Color(0xFFD9221C);
  static const green = Color(0xFF1E8A4F);
  static const mintBg = Color(0xFFDDEFE6);
  static const night = Color(0xFF2B2443);
}

TextStyle fredoka(double size, {FontWeight w = FontWeight.w600, Color color = C.ink, double? height}) =>
    GoogleFonts.fredoka(fontSize: size, fontWeight: w, color: color, height: height);

TextStyle inter(double size, {FontWeight w = FontWeight.w400, Color color = C.ink, double? height}) =>
    GoogleFonts.inter(fontSize: size, fontWeight: w, color: color, height: height);

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: C.primary, surface: C.bg),
    scaffoldBackgroundColor: C.bg,
  );
  return base.copyWith(
    textTheme: GoogleFonts.interTextTheme(base.textTheme).apply(bodyColor: C.ink, displayColor: C.ink),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: C.ink,
      contentTextStyle: inter(14, color: Colors.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );
}
