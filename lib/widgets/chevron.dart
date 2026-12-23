import 'package:flutter/material.dart';

/// A fine arrow without a shaft, pointing to [direction].
class Chevron extends StatelessWidget {
  const Chevron(this.direction, {super.key, this.color});

  final AxisDirection direction;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: axisDirectionToAxis(direction) == Axis.vertical
          ? const Size(20, 8)
          : const Size(6, 12),
      painter: _ChevronPainter(
        direction,
        color ?? Theme.of(context).colorScheme.onSurface,
      ),
    );
  }
}

class _ChevronPainter extends CustomPainter {
  const _ChevronPainter(this.direction, this.color);

  final AxisDirection direction;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Size(width: w, height: h) = size;
    final points = switch (direction) {
      AxisDirection.down => [Offset.zero, Offset(w / 2, h), Offset(w, 0)],
      AxisDirection.up => [Offset(0, h), Offset(w / 2, 0), Offset(w, h)],
      AxisDirection.right => [Offset.zero, Offset(w, h / 2), Offset(0, h)],
      AxisDirection.left => [Offset(w, 0), Offset(0, h / 2), Offset(w, h)],
    };
    canvas.drawPath(
      Path()..addPolygon(points, false),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.25,
    );
  }

  @override
  bool shouldRepaint(_ChevronPainter old) =>
      direction != old.direction || color != old.color;
}
