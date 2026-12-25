import 'package:flutter/material.dart';

class AppColors {
  static const Color lightBg = Color(0xFFF6F5F2);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightBorder = Color(0xFFE3E1DB);
  static const Color lightText = Color(0xFF1C1B19);
  static const Color lightTextSecondary = Color(0xFF6B6860);
  static const Color lightAccent = Color(0xFF2F5D8A);

  static const Color darkBg = Color(0xFF151515);
  static const Color darkSurface = Color(0xFF1D1D1C);
  static const Color darkBorder = Color(0xFF2E2D2B);
  static const Color darkText = Color(0xFFECEAE5);
  static const Color darkTextSecondary = Color(0xFF9A968E);
  static const Color darkAccent = Color(0xFF7FA7CF);

  static const Color goodLight = Color(0xFF2E7D4F);
  static const Color moderateLight = Color(0xFFB7791F);
  static const Color poorLight = Color(0xFFC0392B);
  static const Color offline = Color(0xFF8A867E);

  static const Color goodDark = Color(0xFF5BB381);
  static const Color moderateDark = Color(0xFFE0A845);
  static const Color poorDark = Color(0xFFE36B5E);

  // Fixed, separate colors per metric
  // Temperature
  static const Color tempLight = Color(0xFFC46A2B);
  static const Color tempDark = Color(0xFFE0975C);
  // Humidity
  static const Color humidityLight = Color(0xFF2F6F9F);
  static const Color humidityDark = Color(0xFF7FB0DB);
  // Gas
  static const Color gasLight = Color(0xFF7A5C99);
  static const Color gasDark = Color(0xFFB39DD1);
  // Dust
  static const Color dustLight = Color(0xFF8A6D3B);
  static const Color dustDark = Color(0xFFCDB07A);

  static const List<Color> chartSeriesLight = [
    Color(0xFF2F5D8A),
    Color(0xFFC46A2B),
    Color(0xFF5E8C61),
    Color(0xFF7A6A99),
  ];

  static const List<Color> chartSeriesDark = [
    Color(0xFF7FA7CF),
    Color(0xFFE0975C),
    Color(0xFF8DBA8F),
    Color(0xFFA99BC9),
  ];
}

class AppTheme {
  static ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    scaffoldBackgroundColor: AppColors.lightBg,
    colorScheme: const ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.lightAccent,
      onPrimary: Colors.white,
      secondary: AppColors.lightAccent,
      onSecondary: Colors.white,
      error: AppColors.poorLight,
      onError: Colors.white,
      surface: AppColors.lightSurface,
      onSurface: AppColors.lightText,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.lightSurface,
      foregroundColor: AppColors.lightText,
      elevation: 0,
      scrolledUnderElevation: 0,
      shape: Border(bottom: BorderSide(color: AppColors.lightBorder, width: 1)),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: AppColors.lightSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: const BorderSide(color: AppColors.lightBorder, width: 1),
      ),
      margin: EdgeInsets.zero,
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.lightBorder,
      thickness: 1,
      space: 1,
    ),
  );

  static ThemeData darkTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: AppColors.darkBg,
    colorScheme: const ColorScheme(
      brightness: Brightness.dark,
      primary: AppColors.darkAccent,
      onPrimary: Colors.black,
      secondary: AppColors.darkAccent,
      onSecondary: Colors.black,
      error: AppColors.poorDark,
      onError: Colors.black,
      surface: AppColors.darkSurface,
      onSurface: AppColors.darkText,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.darkSurface,
      foregroundColor: AppColors.darkText,
      elevation: 0,
      scrolledUnderElevation: 0,
      shape: Border(bottom: BorderSide(color: AppColors.darkBorder, width: 1)),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: AppColors.darkSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: const BorderSide(color: AppColors.darkBorder, width: 1),
      ),
      margin: EdgeInsets.zero,
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.darkBorder,
      thickness: 1,
      space: 1,
    ),
  );
}
