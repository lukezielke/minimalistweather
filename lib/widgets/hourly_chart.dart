import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/weather.dart';
import '../l10n/app_localizations.dart';
import '../text/formats.dart';

/// The temperature as a curve and the chance of rain as bars.
///
/// Tapping or dragging sideways picks the hour that is described above.
class HourlyChart extends StatefulWidget {
  const HourlyChart({
    super.key,
    required this.hours,
    required this.selected,
    required this.onSelected,
    this.startsNow = false,
  });

  final List<HourlyWeather> hours;

  /// The index of the picked hour.
  final int selected;
  final ValueChanged<int> onSelected;

  /// Whether the first hour is the current one.
  final bool startsNow;

  @override
  State<HourlyChart> createState() => _HourlyChartState();
}

class _HourlyChartState extends State<HourlyChart> {
  static const _height = 168.0;
  static const _hoursPerLabel = 6;

  // Set by [build] and only used by it.
  late AppLocalizations _texts;
  late Formats _formats;

  int get _last => widget.hours.length - 1;
  int _clamp(int index) => index.clamp(0, _last);

  /// The hour that was touched last, which the page only passes back as
  /// selected with the next frame.
  int? _touched;

  @override
  void didUpdateWidget(HourlyChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    _touched = null;
  }

  void _select(int index) => widget.onSelected(_clamp(index));

  /// Like [_select], with a tick to feel for each new hour.
  void _touch(int index) {
    final hour = _clamp(index);
    if (hour != (_touched ?? widget.selected)) HapticFeedback.selectionClick();
    _touched = hour;
    _select(hour);
  }

  String _timeOf(int index) => widget.startsNow && index == 0
      ? _texts.now
      : _formats.time(widget.hours[index].time);

  String _nameOf(HourlyWeather hour) =>
      _formats.writer.condition(hour.condition, isDay: hour.isDay);

  String _rainOf(HourlyWeather hour) {
    final chance = hour.precipitationProbability;
    return chance == null ? '' : _texts.chanceOfRain(chance);
  }

  String _describe(int index) {
    final hour = widget.hours[index];
    return [
      _timeOf(index),
      _formats.degrees(hour.temperature),
      _nameOf(hour),
      _rainOf(hour),
    ].where((part) => part.isNotEmpty).join(', ');
  }

  @override
  Widget build(BuildContext context) {
    _texts = AppLocalizations.of(context);
    _formats = Formats.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final secondary = theme.textTheme.bodyLarge!.copyWith(
      color: colors.onSurfaceVariant,
    );
    final hour = widget.hours[widget.selected];
    return Semantics(
      container: true,
      excludeSemantics: true,
      slider: true,
      label: _texts.hour,
      value: _describe(widget.selected),
      increasedValue: _describe(_clamp(widget.selected + 1)),
      decreasedValue: _describe(_clamp(widget.selected - 1)),
      onIncrease: () => _select(widget.selected + 1),
      onDecrease: () => _select(widget.selected - 1),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: 12,
            children: [
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: _formats.degrees(hour.temperature),
                      style: theme.textTheme.headlineSmall,
                    ),
                    TextSpan(text: '  ${_nameOf(hour)}'),
                  ],
                ),
                style: theme.textTheme.bodyLarge,
              ),
              Text(
                [
                  _timeOf(widget.selected),
                  _rainOf(hour),
                ].where((part) => part.isNotEmpty).join(', '),
                style: secondary,
              ),
            ],
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              void selectAt(Offset position) =>
                  _touch((position.dx / width * _last).round());
              return Column(
                children: [
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapUp: (details) => selectAt(details.localPosition),
                    onHorizontalDragStart: (details) =>
                        selectAt(details.localPosition),
                    onHorizontalDragUpdate: (details) =>
                        selectAt(details.localPosition),
                    child: RepaintBoundary(
                      child: CustomPaint(
                        size: Size(width, _height),
                        painter: _ChartPainter(
                          hours: widget.hours,
                          selected: widget.selected,
                          color: colors.onSurface,
                          lineColor: colors.outlineVariant,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      for (var i = 0; i <= _last; i += _hoursPerLabel)
                        SizedBox(
                          width: _last == 0
                              ? width
                              : width *
                                    math.min(_hoursPerLabel, _last - i) /
                                    _last,
                          child: Text(
                            _formats.time(widget.hours[i].time),
                            maxLines: 1,
                            softWrap: false,
                            overflow: TextOverflow.fade,
                            style: theme.textTheme.bodySmall!.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ChartPainter extends CustomPainter {
  const _ChartPainter({
    required this.hours,
    required this.selected,
    required this.color,
    required this.lineColor,
  });

  static const _curveTop = 12.0;
  static const _curveBottom = 96.0;
  static const _barsTop = 112.0;
  static const _barWidth = 7.0;

  final List<HourlyWeather> hours;
  final int selected;
  final Color color;
  final Color lineColor;

  @override
  void paint(Canvas canvas, Size size) {
    final points = _points(size.width);
    final stroke = Paint()..style = PaintingStyle.stroke;

    final barPaint = Paint()..color = color.withValues(alpha: 0.28);
    for (final (i, hour) in hours.indexed) {
      final chance = (hour.precipitationProbability ?? 0) / 100;
      if (chance == 0) continue;
      final height = chance * (size.height - _barsTop);
      final center = points[i].dx.clamp(
        _barWidth / 2,
        size.width - _barWidth / 2,
      );
      canvas.drawRect(
        Rect.fromLTWH(
          center - _barWidth / 2,
          size.height - height,
          _barWidth,
          height,
        ),
        barPaint,
      );
    }
    canvas
      ..drawLine(
        Offset(0, size.height),
        Offset(size.width, size.height),
        stroke..color = lineColor,
      )
      ..drawLine(
        Offset(points[selected].dx, 0),
        Offset(points[selected].dx, size.height),
        stroke..color = color.withValues(alpha: 0.5),
      )
      ..drawPath(
        _smoothPath(points),
        stroke
          ..color = color
          ..strokeWidth = 1.5,
      )
      ..drawCircle(points[selected], 5.5, Paint()..color = color);
  }

  List<Offset> _points(double width) {
    final values = [for (final hour in hours) hour.temperature];
    final low = values.reduce(math.min);
    final high = values.reduce(math.max);
    final last = math.max(1, hours.length - 1);
    // A range of at least four degrees, so that small changes look small.
    final range = math.max(4.0, high - low);
    final middle = (low + high) / 2;
    return [
      for (final (i, value) in values.indexed)
        Offset(
          width * i / last,
          (_curveTop + _curveBottom) / 2 -
              (value - middle) / range * (_curveBottom - _curveTop),
        ),
    ];
  }

  /// A Catmull-Rom spline through [points].
  Path _smoothPath(List<Offset> points) {
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      final from = points[i - 1];
      final to = points[i];
      final before = points[math.max(0, i - 2)];
      final after = points[math.min(points.length - 1, i + 1)];
      final control1 = from + (to - before) / 6;
      final control2 = to - (after - from) / 6;
      path.cubicTo(
        control1.dx,
        control1.dy,
        control2.dx,
        control2.dy,
        to.dx,
        to.dy,
      );
    }
    return path;
  }

  @override
  bool shouldRepaint(_ChartPainter old) =>
      hours != old.hours ||
      selected != old.selected ||
      color != old.color ||
      lineColor != old.lineColor;
}
