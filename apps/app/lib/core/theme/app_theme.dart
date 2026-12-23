import 'package:material_ui/material_ui.dart';

/// Brand palette from the approved identity (no other colours in the UI).
abstract final class AppColors {
  static const primary = Color(0xFF3F6B55);
  static const primaryDark = Color(0xFF2B4A3B);
  static const primaryLight = Color(0xFFDCE8DF);
  static const background = Color(0xFFF5EFE3);
  static const sand = Color(0xFFE8DCC4);
  static const accent = Color(0xFFA67C52);
  static const text = Color(0xFF1F2A24);
  static const success = Color(0xFF3F8F5F);
  static const warning = Color(0xFFC98A2B);
  static const error = Color(0xFFB5473F);
}

ThemeData buildAppTheme() {
  const scheme = ColorScheme.light(
    primary: AppColors.primary,
    onPrimary: Colors.white,
    primaryContainer: AppColors.primaryLight,
    onPrimaryContainer: AppColors.primaryDark,
    secondary: AppColors.accent,
    onSecondary: Colors.white,
    secondaryContainer: AppColors.sand,
    onSecondaryContainer: AppColors.text,
    surface: Colors.white,
    onSurface: AppColors.text,
    error: AppColors.error,
    onError: Colors.white,
    outline: AppColors.sand,
  );
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
  const buttonSize = Size(64, 52);
  const buttonText = TextStyle(fontFamily: 'Cairo', fontSize: 17, fontWeight: FontWeight.w700);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.background,
    fontFamily: 'Cairo',
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.primaryDark,
      foregroundColor: Colors.white,
      centerTitle: false,
    ),
    // Every tab bar sits in the dark green app bar.
    tabBarTheme: const TabBarThemeData(
      labelColor: Colors.white,
      unselectedLabelColor: AppColors.primaryLight,
      indicatorColor: AppColors.sand,
      dividerColor: Colors.transparent,
      labelStyle: TextStyle(fontFamily: 'Cairo', fontSize: 16, fontWeight: FontWeight.w700),
      unselectedLabelStyle: TextStyle(fontFamily: 'Cairo', fontSize: 16),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.sand),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: buttonSize, textStyle: buttonText, shape: shape),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: buttonSize,
        textStyle: buttonText,
        shape: shape,
        foregroundColor: AppColors.primaryDark,
        side: const BorderSide(color: AppColors.primary),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
    ),
  );
}
