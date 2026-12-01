import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class TemaApp {
  // Colore principale dell'app (verde petrolio sportivo)
  static const Color _coloreSeme = Color.fromARGB(255, 23, 196, 179);

  static const Map<String, String> _sigleIt = {
    'Petto': 'PT',
    'Schiena': 'SC',
    'Gambe': 'GM',
    'Spalle': 'SP',
    'Braccia': 'BR',
    'Addome': 'AD',
  };

  static const Map<String, String> _sigleEn = {
    'Petto': 'CH',
    'Schiena': 'BK',
    'Gambe': 'LG',
    'Spalle': 'SH',
    'Braccia': 'AR',
    'Addome': 'CR',
  };

  static const Map<String, Color> _coloriCategoria = {
    'Petto': Colors.blue,
    'Schiena': Colors.teal,
    'Gambe': Colors.orange,
    'Spalle': Colors.purple,
    'Braccia': Colors.redAccent,
    'Addome': Colors.green,
  };

  static String siglaCategoria(String categoria, {bool inglese = false}) {
    final mappa = inglese ? _sigleEn : _sigleIt;
    return mappa[categoria] ?? (inglese ? 'EX' : 'ES');
  }

  static Color coloreCategoria(String categoria) =>
      _coloriCategoria[categoria] ?? _coloreSeme;

  static ThemeData get temaChiaro => _costruisciTema(
        ColorScheme.fromSeed(
          seedColor: _coloreSeme,
          brightness: Brightness.light,
        ),
      );

  static ThemeData get temaScuro => _costruisciTema(
        ColorScheme.fromSeed(
          seedColor: _coloreSeme,
          brightness: Brightness.dark,
        ),
      );

  static ThemeData _costruisciTema(ColorScheme colorScheme) {
    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      fontFamily: GoogleFonts.plusJakartaSans().fontFamily,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        titleTextStyle: GoogleFonts.plusJakartaSans(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: colorScheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: colorScheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
        margin: const EdgeInsets.symmetric(vertical: 6),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surfaceContainerLowest,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}
