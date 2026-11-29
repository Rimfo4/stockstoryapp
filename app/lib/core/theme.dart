import 'package:flutter/material.dart';

/// 와이어프레임 색상 (다크 테마). 상승 빨강 / 하락 파랑 (국내 증시 표기)
class AppColors {
  static const background = Color(0xFF000000);
  static const surface = Color(0xFF1C1C1F); // 카드
  static const surfaceHigh = Color(0xFF2A2A2E); // 칩, 보조 버튼
  static const border = Color(0xFF3A3A3F);
  static const primary = Color(0xFFADA3F2); // 연보라 (주요 버튼)
  static const primaryDim = Color(0xFF3B3756); // 선택된 탭 배경
  static const onPrimary = Color(0xFF16141F);
  static const textPrimary = Color(0xFFF5F5F7);
  static const textSecondary = Color(0xFF9A9AA0);
  static const up = Color(0xFFFF6B6B);
  static const down = Color(0xFF5B9BF8);
  static const success = Color(0xFF2EDB6E); // 환생 배지, 사용 가능
  static const danger = Color(0xFFD93A42); // 되돌릴 수 없는 동작
}

/// 등락에 따른 글자색 (0 은 기본색)
Color changeColor(num value) =>
    value > 0 ? AppColors.up : (value < 0 ? AppColors.down : AppColors.textPrimary);

ThemeData buildTheme() {
  const scheme = ColorScheme.dark(
    primary: AppColors.primary,
    onPrimary: AppColors.onPrimary,
    surface: AppColors.surface,
    onSurface: AppColors.textPrimary,
    error: AppColors.up,
  );
  final pill = RoundedRectangleBorder(borderRadius: BorderRadius.circular(28));
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.background,
    appBarTheme: const AppBarTheme(backgroundColor: AppColors.background, elevation: 0, scrolledUnderElevation: 0),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        disabledBackgroundColor: AppColors.surfaceHigh,
        disabledForegroundColor: AppColors.textSecondary,
        minimumSize: const Size.fromHeight(56),
        shape: pill,
        textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.textPrimary,
        side: const BorderSide(color: AppColors.border),
        minimumSize: const Size.fromHeight(56),
        shape: pill,
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.border)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.surfaceHigh)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.primary)),
      hintStyle: const TextStyle(color: AppColors.textSecondary),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}
