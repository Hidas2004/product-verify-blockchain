import 'package:flutter/material.dart';
import '../../core/theme/responsive_text.dart';

/// ═══════════════════════════════════════════════════════════════════════════
/// RESPONSIVE TEXT WIDGETS - Widgets Text responsive sẵn
/// ═══════════════════════════════════════════════════════════════════════════

/// Heading 1 Responsive
class H1 extends StatelessWidget {
  final String text;
  final Color? color;
  final FontWeight? fontWeight;
  final TextAlign? textAlign;

  const H1(
    this.text, {
    super.key,
    this.color,
    this.fontWeight,
    this.textAlign,
  });

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: ResponsiveText.h1(context, color: color, fontWeight: fontWeight),
      textAlign: textAlign,
    );
  }
}

/// Heading 2 Responsive
class H2 extends StatelessWidget {
  final String text;
  final Color? color;
  final FontWeight? fontWeight;
  final TextAlign? textAlign;

  const H2(
    this.text, {
    super.key,
    this.color,
    this.fontWeight,
    this.textAlign,
  });

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: ResponsiveText.h2(context, color: color, fontWeight: fontWeight),
      textAlign: textAlign,
    );
  }
}

/// Heading 3 Responsive
class H3 extends StatelessWidget {
  final String text;
  final Color? color;
  final FontWeight? fontWeight;
  final TextAlign? textAlign;

  const H3(
    this.text, {
    super.key,
    this.color,
    this.fontWeight,
    this.textAlign,
  });

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: ResponsiveText.h3(context, color: color, fontWeight: fontWeight),
      textAlign: textAlign,
    );
  }
}

/// Body Text Responsive
class BodyText extends StatelessWidget {
  final String text;
  final Color? color;
  final FontWeight? fontWeight;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;

  const BodyText(
    this.text, {
    super.key,
    this.color,
    this.fontWeight,
    this.textAlign,
    this.maxLines,
    this.overflow,
  });

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: ResponsiveText.body(context, color: color, fontWeight: fontWeight),
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
    );
  }
}

/// Caption Text Responsive
class CaptionText extends StatelessWidget {
  final String text;
  final Color? color;
  final TextAlign? textAlign;

  const CaptionText(
    this.text, {
    super.key,
    this.color,
    this.textAlign,
  });

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: ResponsiveText.caption(context, color: color),
      textAlign: textAlign,
    );
  }
}
