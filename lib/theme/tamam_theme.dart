import 'package:flutter/material.dart';

/// app colors (from our figma designs)
class TamamColors {
  TamamColors._();

  /// main green for buttons, links, the logo and the splash background
  static const Color primary = Color(0xFF1D7A64);

  /// light mint behind icons, chips and previews
  static const Color mint = Color(0xFFDFF0EA);

  /// page background (light grayish blue)
  static const Color background = Color(0xFFF3F6F8);

  /// card + text field background
  static const Color surface = Color(0xFFFFFFFF);

  /// headings and main text
  static const Color textDark = Color(0xFF13212E);

  /// subtitles, hints, secondary text
  static const Color textMuted = Color(0xFF6B7783);

  /// text field borders + dividers
  static const Color border = Color(0xFFDCE3E8);

  /// accent blue for the illustrations
  static const Color blue = Color(0xFF3A68B8);

  /// error / delete / sign out red
  static const Color error = Color(0xFFD9534F);

  /// light red behind the sign out icon
  static const Color errorLight = Color(0xFFFDE7E6);

  /// color for a medium strength password
  static const Color warning = Color(0xFFE0A100);

  // dark theme colors (from the dark settings design)
  static const Color darkPrimary = Color(0xFF2BAA8E);
  static const Color darkBackground = Color(0xFF0B1B2A);
  static const Color darkSurface = Color(0xFF1A2F43);
  static const Color darkText = Color(0xFFF3F6F8);
  static const Color darkTextMuted = Color(0xFF9EA9B2);
  static const Color darkBorder = Color(0xFF2C4357);
  static const Color darkError = Color(0xFFF08C84);
  static const Color darkMint = Color(0xFF173F3A);

  /// the 6 colors a list can be (new list + change color)
  static const List<Color> listColors = [
    Color(0xFF1D7A64), // green
    Color(0xFF3A68B8), // blue
    Color(0xFF7A5CC4), // purple
    Color(0xFFE0803B), // orange
    Color(0xFFD9534F), // red
    Color(0xFFC9A227), // yellow
  ];
}

/// the app themes. use them in MaterialApp like:
///   theme: TamamTheme.light, darkTheme: TamamTheme.dark, themeMode: ...
///
/// screens that support dark mode get colors from
/// `Theme.of(context).colorScheme`:
///   surface = cards, onSurface = main text, onSurfaceVariant = muted text,
///   outlineVariant = borders, primaryContainer = mint, error = red
class TamamTheme {
  TamamTheme._();

  static final ThemeData light = _build(
    brightness: Brightness.light,
    primary: TamamColors.primary,
    background: TamamColors.background,
    surface: TamamColors.surface,
    text: TamamColors.textDark,
    muted: TamamColors.textMuted,
    border: TamamColors.border,
    error: TamamColors.error,
    mint: TamamColors.mint,
  );

  static final ThemeData dark = _build(
    brightness: Brightness.dark,
    primary: TamamColors.darkPrimary,
    background: TamamColors.darkBackground,
    surface: TamamColors.darkSurface,
    text: TamamColors.darkText,
    muted: TamamColors.darkTextMuted,
    border: TamamColors.darkBorder,
    error: TamamColors.darkError,
    mint: TamamColors.darkMint,
  );

  static ThemeData _build({
    required Brightness brightness,
    required Color primary,
    required Color background,
    required Color surface,
    required Color text,
    required Color muted,
    required Color border,
    required Color error,
    required Color mint,
  }) {
    const radius = BorderRadius.all(Radius.circular(12));

    OutlineInputBorder inputBorder(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: color, width: width),
        );

    final colorScheme =
        ColorScheme.fromSeed(
          seedColor: TamamColors.primary,
          brightness: brightness,
        ).copyWith(
          primary: primary,
          onPrimary: Colors.white,
          primaryContainer: mint,
          onPrimaryContainer: brightness == Brightness.light
              ? TamamColors.primary
              : TamamColors.darkPrimary,
          surface: surface,
          onSurface: text,
          onSurfaceVariant: muted,
          outline: border,
          outlineVariant: border,
          error: error,
          onError: Colors.white,
        );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: background,
      dividerColor: border,
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: text,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w800,
          color: text,
        ),
      ),
      textTheme: TextTheme(
        headlineLarge: TextStyle(
          fontSize: 34,
          fontWeight: FontWeight.w800,
          color: text,
          height: 1.15,
        ),
        headlineSmall: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w800,
          color: text,
        ),
        titleLarge: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          color: text,
        ),
        titleMedium: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: text,
        ),
        bodyLarge: TextStyle(fontSize: 16, color: text),
        bodyMedium: TextStyle(fontSize: 15, color: muted),
        bodySmall: TextStyle(fontSize: 13, color: muted),
        labelLarge: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: text,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        hintStyle: TextStyle(color: muted),
        border: inputBorder(border),
        enabledBorder: inputBorder(border),
        focusedBorder: inputBorder(primary, 1.5),
        errorBorder: inputBorder(error),
        focusedErrorBorder: inputBorder(error, 1.5),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: primary.withValues(alpha: 0.6),
          disabledForegroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size.fromHeight(54),
          shape: const RoundedRectangleBorder(borderRadius: radius),
          textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: surface,
          foregroundColor: text,
          minimumSize: const Size.fromHeight(54),
          side: BorderSide(color: border),
          shape: const RoundedRectangleBorder(borderRadius: radius),
          textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primary,
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        showDragHandle: true,
        dragHandleColor: border,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        indicatorColor: Colors.transparent,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected) ? primary : text,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontSize: 13,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            color: states.contains(WidgetState.selected) ? primary : text,
          ),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
