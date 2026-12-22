import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class C {
  static const primary = Color(0xFF16A34A);
  static const dark = Color(0xFF166534);
  static const light = Color(0xFFDCFCE7);
  static const inactive = Color(0xFF4ADE80);
  static const icon = Color(0xFF22C55E);
  static const text = Color(0xFF14291C);
  static const grey = Color(0xFF5B6F62);
  static const text2 = Color(0xFF4A6252);
  static const divider = Color(0xFFE3F1E6);
  static const border = Color(0xFFCDE8D3);
  static const off = Color(0xFFA3B5A8);
  static const errBg = Color(0xFFFFE6DC);
  static const errFg = Color(0xFFB2400F);
  static const okBg = Color(0xFFD1F5DB);
  static const okFg = Color(0xFF14532D);
  static const blueBg = Color(0xFFDDF0FC);
  static const blueFg = Color(0xFF0B64A0);
}

ThemeData buildTheme(bool dark) {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: C.primary,
      primary: C.primary,
      brightness: dark ? Brightness.dark : Brightness.light,
    ),
    scaffoldBackgroundColor: dark ? const Color(0xFF0B1A10) : Colors.white,
  );
  return base.copyWith(
    textTheme: GoogleFonts.lexendDecaTextTheme(base.textTheme).apply(
      bodyColor: dark ? Colors.white : C.text,
      displayColor: dark ? Colors.white : C.text,
    ),
  );
}

TextStyle ts(double size, {FontWeight w = FontWeight.w400, Color? color, double? h}) =>
    GoogleFonts.lexendDeca(fontSize: size, fontWeight: w, color: color ?? C.text, height: h);

List<BoxShadow> softShadow() => [
      BoxShadow(color: const Color(0x47166534), blurRadius: 22, offset: const Offset(0, 8), spreadRadius: -12),
    ];
