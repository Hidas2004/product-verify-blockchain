import 'package:flutter/material.dart';

/// ═══════════════════════════════════════════════════════════════════════════
/// RESPONSIVE HELPER - Tiện ích giúp xử lý overflow và responsive design
/// ═══════════════════════════════════════════════════════════════════════════

class ResponsiveHelper {
  ResponsiveHelper._();

  // Breakpoints
  static const double _smallScreen = 360;
  static const double _mediumScreen = 600;
  static const double _largeScreen = 900;

  /// Kiểm tra màn hình nhỏ (< 360px)
  static bool isSmallScreen(BuildContext context) {
    return MediaQuery.of(context).size.width < _smallScreen;
  }

  /// Kiểm tra màn hình vừa (>= 360px && < 600px)
  static bool isMediumScreen(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    return width >= _smallScreen && width < _mediumScreen;
  }

  /// Kiểm tra màn hình lớn (>= 600px)
  static bool isLargeScreen(BuildContext context) {
    return MediaQuery.of(context).size.width >= _mediumScreen;
  }

  /// Kiểm tra tablet (>= 600px && < 900px)
  static bool isTablet(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    return width >= _mediumScreen && width < _largeScreen;
  }

  /// Kiểm tra desktop (>= 900px)
  static bool isDesktop(BuildContext context) {
    return MediaQuery.of(context).size.width >= _largeScreen;
  }

  /// Lấy font size responsive
  /// - small: màn hình < 360px
  /// - medium: màn hình >= 360px
  /// - large: màn hình >= 600px (optional)
  static double fontSize(
    BuildContext context, {
    required double small,
    required double medium,
    double? large,
  }) {
    if (isLargeScreen(context) && large != null) return large;
    if (isSmallScreen(context)) return small;
    return medium;
  }

  /// Lấy padding responsive
  static double padding(
    BuildContext context, {
    required double small,
    required double medium,
    double? large,
  }) {
    if (isLargeScreen(context) && large != null) return large;
    if (isSmallScreen(context)) return small;
    return medium;
  }

  /// Lấy spacing responsive
  static double spacing(
    BuildContext context, {
    required double small,
    required double medium,
    double? large,
  }) {
    if (isLargeScreen(context) && large != null) return large;
    if (isSmallScreen(context)) return small;
    return medium;
  }

  /// Lấy icon size responsive
  static double iconSize(
    BuildContext context, {
    double small = 20,
    double medium = 24,
    double large = 28,
  }) {
    if (isLargeScreen(context)) return large;
    if (isSmallScreen(context)) return small;
    return medium;
  }

  /// Lấy button padding responsive
  static EdgeInsets buttonPadding(BuildContext context) {
    return EdgeInsets.symmetric(
      horizontal: isSmallScreen(context) ? 12 : 16,
      vertical: isSmallScreen(context) ? 8 : 12,
    );
  }

  /// Lấy card padding responsive
  static EdgeInsets cardPadding(BuildContext context) {
    return EdgeInsets.all(
      isSmallScreen(context) ? 12 : 16,
    );
  }

  /// Lấy horizontal screen padding
  static EdgeInsets screenPadding(BuildContext context) {
    return EdgeInsets.symmetric(
      horizontal: isSmallScreen(context) ? 12 : 16,
      vertical: isSmallScreen(context) ? 8 : 12,
    );
  }

  /// Lấy max width cho text để tránh overflow
  static double maxTextWidth(BuildContext context, {double percentage = 0.8}) {
    return MediaQuery.of(context).size.width * percentage;
  }

  /// Lấy chat bubble max width
  static double chatBubbleMaxWidth(BuildContext context) {
    return MediaQuery.of(context).size.width * (isSmallScreen(context) ? 0.80 : 0.75);
  }

  /// Text style responsive cho title
  static TextStyle titleStyle(BuildContext context, {Color? color}) {
    return TextStyle(
      fontSize: fontSize(context, small: 18, medium: 22, large: 24),
      fontWeight: FontWeight.bold,
      color: color,
    );
  }

  /// Text style responsive cho subtitle
  static TextStyle subtitleStyle(BuildContext context, {Color? color}) {
    return TextStyle(
      fontSize: fontSize(context, small: 13, medium: 15, large: 16),
      color: color,
    );
  }

  /// Text style responsive cho body
  static TextStyle bodyStyle(BuildContext context, {Color? color}) {
    return TextStyle(
      fontSize: fontSize(context, small: 14, medium: 15, large: 16),
      color: color,
    );
  }

  /// Text style responsive cho caption
  static TextStyle captionStyle(BuildContext context, {Color? color}) {
    return TextStyle(
      fontSize: fontSize(context, small: 11, medium: 13, large: 14),
      color: color,
    );
  }

  /// Border radius responsive
  static double borderRadius(BuildContext context) {
    return isSmallScreen(context) ? 8 : 12;
  }

  /// Button height responsive
  static double buttonHeight(BuildContext context) {
    return isSmallScreen(context) ? 44 : 48;
  }

  /// AppBar height responsive
  static double appBarHeight(BuildContext context) {
    return isSmallScreen(context) ? 56 : 64;
  }
}

/// Extension cho BuildContext để dễ sử dụng
extension ResponsiveContext on BuildContext {
  bool get isSmallScreen => ResponsiveHelper.isSmallScreen(this);
  bool get isMediumScreen => ResponsiveHelper.isMediumScreen(this);
  bool get isLargeScreen => ResponsiveHelper.isLargeScreen(this);
  bool get isTablet => ResponsiveHelper.isTablet(this);
  bool get isDesktopScreen => ResponsiveHelper.isDesktop(this);

  double responsiveFontSize({
    required double small,
    required double medium,
    double? large,
  }) =>
      ResponsiveHelper.fontSize(this, small: small, medium: medium, large: large);

  double responsivePadding({
    required double small,
    required double medium,
    double? large,
  }) =>
      ResponsiveHelper.padding(this, small: small, medium: medium, large: large);

  double get responsiveIconSize => ResponsiveHelper.iconSize(this);
  EdgeInsets get responsiveScreenPadding => ResponsiveHelper.screenPadding(this);
  EdgeInsets get responsiveCardPadding => ResponsiveHelper.cardPadding(this);
  double get responsiveBorderRadius => ResponsiveHelper.borderRadius(this);
}
