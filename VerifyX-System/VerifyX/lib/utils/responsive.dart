import 'package:flutter/material.dart';

/// ═══════════════════════════════════════════════════════════════════════════
/// RESPONSIVE UTILITY - Hỗ trợ responsive cho web & mobile
/// ═══════════════════════════════════════════════════════════════════════════

class Responsive {
  /// Breakpoints
  static const double mobile = 600;
  static const double tablet = 850;
  static const double desktop = 1200;

  /// Check device type
  static bool isMobile(BuildContext context) =>
      MediaQuery.of(context).size.width < mobile;

  static bool isTablet(BuildContext context) =>
      MediaQuery.of(context).size.width >= mobile &&
      MediaQuery.of(context).size.width < desktop;

  static bool isDesktop(BuildContext context) =>
      MediaQuery.of(context).size.width >= desktop;

  /// Responsive value based on screen size
  static T value<T>(
    BuildContext context, {
    required T mobile,
    T? tablet,
    required T desktop,
  }) {
    if (isDesktop(context)) return desktop;
    if (isTablet(context)) return tablet ?? desktop;
    return mobile;
  }

  /// Responsive font size
  static double fontSize(
    BuildContext context, {
    required double mobile,
    double? tablet,
    required double web,
  }) {
    return value(
      context,
      mobile: mobile,
      tablet: tablet,
      desktop: web,
    );
  }

  /// Responsive padding
  static double padding(
    BuildContext context, {
    required double mobile,
    double? tablet,
    required double web,
  }) {
    return value(
      context,
      mobile: mobile,
      tablet: tablet,
      desktop: web,
    );
  }

  /// Responsive spacing
  static double spacing(
    BuildContext context, {
    required double mobile,
    required double web,
  }) {
    return isDesktop(context) ? web : mobile;
  }

  /// Get max content width for web
  static double maxContentWidth(BuildContext context) {
    return value(
      context,
      mobile: double.infinity,
      desktop: 1200,
    );
  }

  /// Get responsive card width
  static double cardWidth(BuildContext context) {
    return value(
      context,
      mobile: MediaQuery.of(context).size.width * 0.9,
      desktop: 400,
    );
  }
}

/// Extension cho BuildContext
extension ResponsiveExtension on BuildContext {
  bool get isMobile => Responsive.isMobile(this);
  bool get isTablet => Responsive.isTablet(this);
  bool get isDesktop => Responsive.isDesktop(this);

  double get maxContentWidth => Responsive.maxContentWidth(this);
}
