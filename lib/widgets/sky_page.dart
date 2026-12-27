import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/sky_palette.dart';

/// A full-screen page in the colours of [palette], which fades to a new one.
class SkyPage extends StatelessWidget {
  const SkyPage({
    super.key,
    required this.palette,
    this.initialPalette,
    required this.child,
  });

  static const fadeDuration = Duration(milliseconds: 1200);

  /// How long the text takes to change between dark and light. Short, as it is
  /// hard to read halfway.
  static const _textDuration = Duration(milliseconds: 350);

  final SkyPalette palette;

  /// Where the page fades from when it first appears, if anywhere.
  final SkyPalette? initialPalette;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isStill = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder(
      tween: SkyColorsTween(
        begin: isStill ? null : initialPalette?.colors,
        end: palette.colors,
      ),
      duration: isStill ? Duration.zero : fadeDuration,
      curve: Curves.easeInOut,
      builder: (_, colors, child) => TweenAnimationBuilder(
        tween: Tween<double>(end: colors.hasLightText ? 1 : 0),
        duration: isStill ? Duration.zero : _textDuration,
        curve: Curves.easeInOut,
        builder: (_, amount, child) =>
            _Colored(colors: colors.withLightText(amount), child: child!),
        child: child,
      ),
      child: Stack(
        children: [
          const Positioned.fill(child: _Tint()),
          child,
        ],
      ),
    );
  }
}

class _Colored extends StatelessWidget {
  const _Colored({required this.colors, required this.child});

  final SkyColors colors;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = colors.theme;
    final icons = theme.brightness == Brightness.dark
        ? Brightness.light
        : Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarBrightness: theme.brightness,
        statusBarIconBrightness: icons,
        systemNavigationBarColor: colors.background,
        systemNavigationBarIconBrightness: icons,
      ),
      child: Theme(
        data: theme,
        // Unlike [Material], this doesn't start a second animation.
        child: ColoredBox(
          color: colors.background,
          child: Material(
            type: MaterialType.transparency,
            child: DefaultTextStyle.merge(
              style: theme.textTheme.bodyMedium,
              child: child,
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
