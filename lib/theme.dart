import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class C {
  static const primary = Color(0xFF087F89);
  static const dark = Color(0xFF066B73);
  static const light = Color(0xFFDFF6F7);
  static const inactive = Color(0xFF3FAEB8);
  static const icon = Color(0xFF14B8C4);
  static const text = Color(0xFF12292D);
  static const grey = Color(0xFF5A7276);
  static const text2 = Color(0xFF4A666A);
  static const divider = Color(0xFFE3F1F2);
  static const border = Color(0xFFCFE6E8);
  static const off = Color(0xFF9FB4B7);
  static const errBg = Color(0xFFFFE6DC);
  static const errFg = Color(0xFFB2400F);
  static const okBg = Color(0xFFD2F2F4);
  static const okFg = Color(0xFF055E66);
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
    scaffoldBackgroundColor: dark ? const Color(0xFF0E1D20) : Colors.white,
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
      BoxShadow(color: const Color(0x470A505A), blurRadius: 22, offset: const Offset(0, 8), spreadRadius: -12),
    ];
