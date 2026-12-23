import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Text in the app's font.
class WeatherText extends StatelessWidget {
  const WeatherText(
    this.text, {
    super.key,
    required this.size,
    required this.color,
    this.weight = FontWeight.w400,
    this.textAlign,
  });

  final String text;
  final double size;
  final Color? color;
  final FontWeight weight;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: textAlign,
      style: GoogleFonts.openSans(
        fontSize: size,
        fontWeight: weight,
        color: color,
        // Use the font's own line height instead of the Material 3 default.
        height: kTextHeightNone,
      ),
    );
  }
}
