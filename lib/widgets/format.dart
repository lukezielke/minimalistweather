/// Formats a temperature without decimals and with a proper minus sign.
String formatDegrees(double value) {
  final degrees = value.round();
  return degrees < 0 ? '−${-degrees}°' : '$degrees°';
}

/// Formats an amount of rain. Small amounts keep one decimal.
String formatMillimetres(double value) {
  final rounded = (value * 10).round() / 10;
  final isWhole = rounded == 0 || rounded >= 1;
  return '${isWhole ? rounded.round() : rounded} mm';
}
