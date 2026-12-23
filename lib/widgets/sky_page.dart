import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/sky_palette.dart';

/// A full-screen page in the colours of [palette].
class SkyPage extends StatelessWidget {
  const SkyPage({super.key, required this.palette, required this.child});

  final SkyPalette palette;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = palette.theme;
    final icons = theme.brightness == Brightness.dark
        ? Brightness.light
        : Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarBrightness: theme.brightness,
        statusBarIconBrightness: icons,
        systemNavigationBarColor: palette.background,
        systemNavigationBarIconBrightness: icons,
      ),
      child: Theme(
        data: theme,
        child: Material(
          color: palette.background,
          child: DefaultTextStyle.merge(
            style: theme.textTheme.bodyMedium,
            child: Stack(
              children: [
                const Positioned.fill(child: _Tint()),
                child,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Slowly darkens and brightens the background by a few shades.
///
/// There are only about ten visible steps on the way, so this updates twice a
/// second instead of drawing every frame, which would drain the battery.
class _Tint extends StatefulWidget {
  const _Tint();

  @override
  State<_Tint> createState() => _TintState();
}

class _TintState extends State<_Tint> {
  static const _step = Duration(milliseconds: 500);
  static const _stepsPerCycle = 48;
  static const _maxOpacity = 0.05;

  Timer? _timer;
  final _tick = ValueNotifier(0);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isMoving =
        TickerMode.valuesOf(context).enabled &&
        !MediaQuery.disableAnimationsOf(context);
    if (isMoving) {
      _timer ??= Timer.periodic(_step, (_) => _tick.value++);
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _tick.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurface;
    return RepaintBoundary(
      child: ValueListenableBuilder(
        valueListenable: _tick,
        builder: (_, tick, _) {
          final wave = (1 - math.cos(tick / _stepsPerCycle * 2 * math.pi)) / 2;
          return ColoredBox(color: color.withValues(alpha: wave * _maxOpacity));
        },
      ),
    );
  }
}
