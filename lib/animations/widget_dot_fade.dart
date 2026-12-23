import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Loading indicator: three dots fading in and out one after another.
class WidgetDotFade extends StatefulWidget {
  const WidgetDotFade({super.key});

  @override
  State<WidgetDotFade> createState() => _WidgetDotFadeState();
}

class _WidgetDotFadeState extends State<WidgetDotFade>
    with SingleTickerProviderStateMixin {
  static const _dotCount = 3;

  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        width: 64,
        height: 40,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            for (var i = 0; i < _dotCount; i++)
              FadeTransition(
                opacity: _DelayTween(
                  begin: 0.1,
                  end: 1,
                  delay: i * 0.2,
                ).animate(_controller),
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: Colors.lightBlue[300],
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Runs through a sine wave between [begin] and [end], shifted by [delay].
class _DelayTween extends Tween<double> {
  _DelayTween({super.begin, super.end, required this.delay});

  final double delay;

  @override
  double lerp(double t) =>
      super.lerp((math.sin((t - delay) * 2 * math.pi) + 1) / 2);
}
