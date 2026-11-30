import 'package:material_ui/material_ui.dart';

import 'cores_aplicativo.dart';
import 'espacos.dart';

/// Tema Material 3 do AgendaNexo: minimalista (RNF02) e de cores frias (RNF01).
abstract final class TemaAplicativo {
  static ThemeData get claro {
    final esquema = ColorScheme.fromSeed(
      seedColor: CoresAplicativo.primaria,
      primary: CoresAplicativo.primaria,
      secondary: CoresAplicativo.secundaria,
      surface: CoresAplicativo.superficie,
      error: CoresAplicativo.erro,
      onSurface: CoresAplicativo.texto,
      onSurfaceVariant: CoresAplicativo.textoSecundario,
      outline: CoresAplicativo.borda,
    );

    final bordaCampo = OutlineInputBorder(
      borderRadius: BorderRadius.circular(Raios.md),
      borderSide: const BorderSide(color: CoresAplicativo.borda),
    );

    final base = ThemeData(useMaterial3: true, colorScheme: esquema);

    return base.copyWith(
      scaffoldBackgroundColor: CoresAplicativo.fundo,
      textTheme: base.textTheme.copyWith(
        headlineSmall: base.textTheme.headlineSmall?.copyWith(
          fontWeight: FontWeight.w600,
          color: CoresAplicativo.texto,
        ),
        titleLarge: base.textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w600,
          color: CoresAplicativo.texto,
        ),
        titleMedium: base.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w600,
          color: CoresAplicativo.texto,
        ),
        bodyMedium: base.textTheme.bodyMedium?.copyWith(
          color: CoresAplicativo.textoSecundario,
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: CoresAplicativo.fundo,
        foregroundColor: CoresAplicativo.texto,
        elevation: 0,
        scrolledUnderElevation: 1,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: CoresAplicativo.superficie,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Raios.lg),
          side: const BorderSide(color: CoresAplicativo.borda),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: CoresAplicativo.superficie,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: Espacos.md,
          vertical: Espacos.md,
        ),
        border: bordaCampo,
        enabledBorder: bordaCampo,
        focusedBorder: bordaCampo.copyWith(
          borderSide: const BorderSide(
            color: CoresAplicativo.primaria,
            width: 2,
          ),
        ),
        errorBorder: bordaCampo.copyWith(
          borderSide: const BorderSide(color: CoresAplicativo.erro),
        ),
        focusedErrorBorder: bordaCampo.copyWith(
          borderSide: const BorderSide(color: CoresAplicativo.erro, width: 2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          // Largura mínima normal: em formulários a coluna estica o botão;
          // em diálogos ele fica do tamanho do texto.
          minimumSize: const Size(64, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Raios.md),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          // Largura mínima normal: em formulários a coluna estica o botão;
          // em diálogos ele fica do tamanho do texto.
          minimumSize: const Size(64, 52),
          side: const BorderSide(color: CoresAplicativo.borda),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Raios.md),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Raios.sm),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: CoresAplicativo.borda,
        space: 1,
      ),
    );
  }
}
