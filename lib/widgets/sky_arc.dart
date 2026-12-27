import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/moon.dart';
import '../models/sun_path.dart';
import '../text/formats.dart';

/// The way of the sun or the moon across the sky, between the times of
/// sunrise and sunset.
class SkyArc extends StatelessWidget {
  const SkyArc(this.path, {super.key, this.moon, this.isSouthern = false});

  final SunPath path;

  /// Shown at night.
  final Moon? moon;

  /// Whether the place is south of the equator, where the moon is upside down.
  final bool isSouthern;

  @override
  Widget build(BuildContext context) {
    final SunPath(:start, :end, :isDay) = path;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final texts = AppLocalizations.of(context);
    final formats = Formats.of(context);
    final quiet = theme.textTheme.bodyMedium!.copyWith(
      color: colors.onSurfaceVariant,
    );
    final moon = isDay ? null : this.moon;
    final scale = (MediaQuery.textScalerOf(context).scale(16) / 16).clamp(1, 2);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CustomPaint(
          painter: _ArcPainter(
            progress: path.progress,
            moon: moon,
            isSouthern: isSouthern,
            color: colors.onSurface,
            lineColor: colors.outlineVariant,
          ),
          child: Container(
            height: 64 + 36.0 * scale,
            alignment: Alignment.bottomCenter,
            padding: const EdgeInsets.only(bottom: 10),
            child: moon == null
                ? null
                : FractionallySizedBox(
                    widthFactor: 0.6,
                    child: Text(
                      _nameOf(moon.phase, texts),
                      textAlign: TextAlign.center,
                      style: quiet,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 10),
        if (start == null || end == null)
          Text(
            isDay ? texts.sunNeverSets : texts.sunNeverRises,
            textAlign: TextAlign.center,
            style: quiet,
          )
        else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 20,
            children: [
              for (final (label, time, align) in [
                (isDay ? texts.sunrise : texts.sunset, start, TextAlign.start),
                (isDay ? texts.sunset : texts.sunrise, end, TextAlign.end),
              ])
                Expanded(
                  child: MergeSemantics(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(label, textAlign: align, style: quiet),
                        Text(
                          formats.time(time),
                          textAlign: align,
                          style: theme.textTheme.titleLarge,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

String _nameOf(MoonPhase phase, AppLocalizations texts) => switch (phase) {
  MoonPhase.newMoon => texts.newMoon,
  MoonPhase.waxingCrescent => texts.waxingCrescent,
  MoonPhase.firstQuarter => texts.firstQuarter,
  MoonPhase.waxingGibbous => texts.waxingGibbous,
  MoonPhase.fullMoon => texts.fullMoon,
  MoonPhase.waningGibbous => texts.waningGibbous,
  MoonPhase.lastQuarter => texts.lastQuarter,
  MoonPhase.waningCrescent => texts.waningCrescent,
};

class _ArcPainter extends CustomPainter {
  const _ArcPainter({
    required this.progress,
    required this.moon,
    required this.isSouthern,
    required this.color,
    required this.lineColor,
  });

  static const _sunRadius = 6.5;
  static const _moonRadius = 10.0;

  final double? progress;
  final Moon? moon;
  final bool isSouthern;
  final Color color;
  final Color lineColor;

  @override
  void paint(Canvas canvas, Size size) {
    const top = _moonRadius + 1;
    Offset at(double x) => Offset(
      size.width * x,
      size.height - (size.height - top) * math.sin(math.pi * x),
    );
    Path arc(double from, double to) => Path()
      ..addPolygon([
        for (var i = 0; i <= 80; i++) at(from + (to - from) * i / 80),
      ], false);
    Paint line(Color color, double width) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;

    canvas.drawLine(
      Offset(0, size.height),
      Offset(size.width, size.height),
      line(lineColor, 1),
    );
    final progress = this.progress;
    if (progress == null) {
      canvas.drawPath(arc(0, 1), line(color, 1.25));
      return;
    }

    final center = at(progress);
    final radius = moon == null ? _sunRadius : _moonRadius;
    canvas.save();
    // Leaves a gap around the sun or the moon.
    canvas.clipPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect((Offset.zero & size).inflate(20))
        ..addOval(Rect.fromCircle(center: center, radius: radius + 4)),
    );
    canvas.drawPath(arc(progress, 1), line(lineColor, 1.25));
    canvas.drawPath(arc(0, progress), line(color, 1.25));
    canvas.restore();

    if (moon case final moon?) {
      _paintMoon(canvas, center, moon);
    } else {
      canvas.drawCircle(center, radius, Paint()..color = color);
    }
  }

  void _paintMoon(Canvas canvas, Offset center, Moon moon) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    // North of the equator, the light comes from the right first.
    if (moon.isWaxing == isSouthern) canvas.scale(-1, 1);
    final disc = Rect.fromCircle(center: Offset.zero, radius: _moonRadius);
    final light = math.cos(moon.angle * math.pi / 180);
    canvas.drawPath(
      Path()
        ..arcTo(disc, -math.pi / 2, math.pi, true)
        // The edge of the shadow is half an ellipse.
        ..arcTo(
          Rect.fromCenter(
            center: Offset.zero,
            width: disc.width * light.abs(),
            height: disc.height,
          ),
          math.pi / 2,
          light > 0 ? -math.pi : math.pi,
          false,
        ),
      Paint()..color = color,
    );
    canvas.drawCircle(
      Offset.zero,
      _moonRadius,
      Paint()
        ..color = color.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ArcPainter old) =>
      progress != old.progress ||
      moon?.angle != old.moon?.angle ||
      isSouthern != old.isSouthern ||
      color != old.color ||
      lineColor != old.lineColor;
}
