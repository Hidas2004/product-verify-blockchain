import 'package:flutter/material.dart';
import '../constants/app_sizes.dart';
import '../../utils/responsive.dart';

/// ═══════════════════════════════════════════════════════════════════════════
/// RESPONSIVE TEXT STYLES - TextStyle tự động điều chỉnh theo màn hình
/// ═══════════════════════════════════════════════════════════════════════════

class ResponsiveText {
  ResponsiveText._();

  /// Heading 1 - Responsive
  static TextStyle h1(BuildContext context, {Color? color, FontWeight? fontWeight}) {
    return TextStyle(
      fontSize: Responsive.fontSize(
        context,
        mobile: AppSizes.font2XL,
        web: AppSizes.webFont3XL,
      ),
      fontWeight: fontWeight ?? FontWeight.bold,
      color: color,
    );
  }

  /// Heading 2 - Responsive
  static TextStyle h2(BuildContext context, {Color? color, FontWeight? fontWeight}) {
    return TextStyle(
      fontSize: Responsive.fontSize(
        context,
        mobile: AppSizes.fontXL,
        web: AppSizes.webFont2XL,
      ),
      fontWeight: fontWeight ?? FontWeight.bold,
      color: color,
    );
  }

  /// Heading 3 - Responsive
  static TextStyle h3(BuildContext context, {Color? color, FontWeight? fontWeight}) {
    return TextStyle(
      fontSize: Responsive.fontSize(
        context,
        mobile: AppSizes.fontLG,
        web: AppSizes.webFontXL,
      ),
      fontWeight: fontWeight ?? FontWeight.w600,
      color: color,
    );
  }

  /// Body Large - Responsive
  static TextStyle bodyLarge(BuildContext context, {Color? color, FontWeight? fontWeight}) {
    return TextStyle(
      fontSize: Responsive.fontSize(
        context,
        mobile: AppSizes.fontMD,
        web: AppSizes.webFontLG,
      ),
      fontWeight: fontWeight,
      color: color,
    );
  }

  /// Body - Responsive
  static TextStyle body(BuildContext context, {Color? color, FontWeight? fontWeight}) {
    return TextStyle(
      fontSize: Responsive.fontSize(
        context,
        mobile: AppSizes.fontSM,
        web: AppSizes.webFontMD,
      ),
      fontWeight: fontWeight,
      color: color,
    );
  }

  /// Body Small - Responsive
  static TextStyle bodySmall(BuildContext context, {Color? color, FontWeight? fontWeight}) {
    return TextStyle(
      fontSize: Responsive.fontSize(
        context,
        mobile: AppSizes.fontXS,
        web: AppSizes.webFontSM,
      ),
      fontWeight: fontWeight,
      color: color,
    );
  }

  /// Caption - Responsive
  static TextStyle caption(BuildContext context, {Color? color}) {
    return TextStyle(
      fontSize: Responsive.fontSize(
        context,
        mobile: AppSizes.fontXS,
        web: AppSizes.webFontXS,
      ),
      color: color ?? Colors.grey[600],
    );
  }

  /// Button Text - Responsive
  static TextStyle button(BuildContext context, {Color? color}) {
    return TextStyle(
      fontSize: Responsive.fontSize(
        context,
        mobile: AppSizes.fontMD,
        web: AppSizes.webFontMD,
      ),
      fontWeight: FontWeight.w600,
      color: color,
    );
  }
}

/// Extension để dùng nhanh
extension ResponsiveTextExtension on BuildContext {
  TextStyle get h1 => ResponsiveText.h1(this);
  TextStyle get h2 => ResponsiveText.h2(this);
  TextStyle get h3 => ResponsiveText.h3(this);
  TextStyle get bodyLarge => ResponsiveText.bodyLarge(this);
  TextStyle get body => ResponsiveText.body(this);
  TextStyle get bodySmall => ResponsiveText.bodySmall(this);
  TextStyle get caption => ResponsiveText.caption(this);
  TextStyle get button => ResponsiveText.button(this);
}
