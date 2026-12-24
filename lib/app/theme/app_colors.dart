import 'package:flutter/material.dart';

class AppColors {
  // Primary Court Teal Color Palette (Matching Court / Arena Theme)
  static const Color primary =
      Color(0xFF00A88F); // Vibrant Teal Accent (#00A88F)
  static const Color primaryDark =
      Color(0xFF02473D); // Dark Emerald Header (#02473D)
  static const Color primaryLight = Color(0xFF33C2A9); // Soft Light Teal Accent
  static const Color secondary =
      Color(0xFFEAB308); // Gold / Yellow Badge Accent (#EAB308)
  static const Color accent = Color(0xFF00BFA5); // Bright Teal Accent
  static const Color vibrantRed =
      Color(0xFFE4405F); // Instagram Pink / Red Accent

  // Light Mode Primary Reference
  static const Color lightPrimary = Color(0xFF00A88F);

  // AppBar & Action Colors
  static const Color lightBlueAppBar = Color(0xFF02473D); // Dark Emerald Header
  static const Color sageGreenAppBar =
      lightBlueAppBar; // Alias for backward compatibility
  static const Color lightBlueBg =
      Color(0xFFE6F7F5); // Soft Light Teal Background Tint
  static const Color lightBlueBorder = Color(0xFFB2EBF2); // Soft Teal Border
  static const Color darkAppBar = Color(0xFF0F172A); // Slate Dark Navy Header

  // Neutral Colors - Dark Mode
  static const Color darkBackground =
      Color(0xFF0F172A); // Pitch Slate Dark Navy Background
  static const Color darkCard =
      Color(0xFF1E293B); // Rich Slate Dark Navy Surface Card
  static const Color darkInputBg =
      Color(0xFF1E293B); // Input Field Fill Dark Navy
  static const Color darkBorder =
      Color(0xFF334155); // Subtle Slate Border Color

  // Neutral Colors - Light Mode
  static const Color lightBackground =
      Color(0xFFF8FAFC); // Clean Soft Light Slate
  static const Color lightCard = Color(0xFFFFFFFF); // Pure White Surface
  static const Color lightInputBg = Color(0xFFF1F5F9); // Soft Light Slate Input
  static const Color lightBorder =
      Color(0xFFE2E8F0); // Subtle Light Border (#E2E8F0)

  // Text Colors - Dark Mode
  static const Color textPrimaryDark = Color(0xFFF8FAFC); // Crisp White Slate
  static const Color textSecondaryDark =
      Color(0xFF94A3B8); // Muted Secondary Slate
  static const Color textMutedDark = Color(0xFF64748B); // Muted Dark Text

  // Text Colors - Light Mode
  static const Color textPrimaryLight =
      Color(0xFF0F172A); // Deep Slate Primary (#0F172A)
  static const Color textSecondaryLight =
      Color(0xFF64748B); // Secondary Slate Muted
  static const Color textMutedLight = Color(0xFF94A3B8); // Light Muted Text

  // Status Colors
  static const Color success = Color(0xFF00A88F);
  static const Color error = Color(0xFFFF3B30);
  static const Color warning = Color(0xFFEAB308);

  // Hero Image Overlay Gradient
  static const List<Color> heroGradientDark = [
    Colors.transparent,
    Color(0xCC0F172A),
    Color(0xFF0F172A),
  ];

  static const List<Color> heroGradientLight = [
    Colors.transparent,
    Color(0x99F8FAFC),
    Color(0xFFF8FAFC),
  ];
}

extension ThemeContextExtension on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  Color get appBarColor =>
      isDark ? AppColors.darkAppBar : AppColors.lightBlueAppBar;
  Color get backgroundColor =>
      isDark ? AppColors.darkBackground : AppColors.lightBackground;
  Color get cardColor => isDark ? AppColors.darkCard : AppColors.lightCard;
  Color get inputBgColor =>
      isDark ? AppColors.darkInputBg : AppColors.lightInputBg;
  Color get borderColor =>
      isDark ? AppColors.darkBorder : AppColors.lightBorder;
  Color get textPrimary =>
      isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
  Color get textSecondary =>
      isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;
  Color get textMuted =>
      isDark ? AppColors.textMutedDark : AppColors.textMutedLight;
}
