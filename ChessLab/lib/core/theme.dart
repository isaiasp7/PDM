import 'package:flutter/material.dart';

/// Paleta Bege Clássico (única paleta implementada conforme solicitado).
class ChessLabColors {
  static const Color background = Color(0xFFF4EEE1);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color ink = Color(0xFF1B1A17);
  static const Color accent = Color(0xFFBF9359);

  static const Color muted = Color(0xFF6F6A5F);
  static const Color border = Color(0xFFE3D8C5);
  static const Color subtle = Color(0xFFEDE4D3);
  static const Color accentSoft = Color(0xFFF3E8D4);

  // Cores do tabuleiro
  static const Color lightSquare = Color(0xFFF7F2E8);
  static const Color darkSquare = Color(0xFFBF9359);
  static const Color lastFromLight = Color(0xFFEEDDBB);
  static const Color lastFromDark = Color(0xFFC99D62);
  static const Color lastToLight = Color(0xFFE6CD9C);
  static const Color lastToDark = Color(0xFFA97B3F);
}

ThemeData buildChessLabTheme() {
  return ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: ChessLabColors.background,
    colorScheme: const ColorScheme.light(
      primary: ChessLabColors.ink,
      secondary: ChessLabColors.accent,
      surface: ChessLabColors.surface,
      onPrimary: ChessLabColors.surface,
      onSecondary: ChessLabColors.surface,
      onSurface: ChessLabColors.ink,
    ),
    textTheme: const TextTheme(
      headlineMedium: TextStyle(
        fontSize: 27,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.8,
        color: ChessLabColors.ink,
      ),
      titleLarge: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
        color: ChessLabColors.ink,
      ),
      titleMedium: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: ChessLabColors.ink,
      ),
      bodyMedium: TextStyle(
        fontSize: 13,
        color: ChessLabColors.ink,
      ),
      bodySmall: TextStyle(
        fontSize: 11,
        color: ChessLabColors.muted,
      ),
    ),
  );
}
