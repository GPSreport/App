import 'package:flutter/material.dart';

/// Configuración del tema de la aplicación ReportApp
/// usando Material Design con tonalidad roja
class AppTheme {
  /// Tema claro con esquema de colores rojo para ReportApp
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFFDC2626), // Rojo-600
        brightness: Brightness.light,
      ),
    );
  }

  /// Tema oscuro (opcional, para futuras implementaciones)
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFFDC2626), // Rojo-600
        brightness: Brightness.dark,
      ),
    );
  }
}
