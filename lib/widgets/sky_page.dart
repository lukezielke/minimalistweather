import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/sky_palette.dart';

/// A full-screen page in the colours of [palette], which fades to a new one.
class SkyPage extends StatelessWidget {
  const SkyPage({super.key, required this.palette, required this.child});

  static const fadeDuration = Duration(milliseconds: 1200);

  final SkyPalette palette;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isStill = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder(
      tween: SkyColorsTween(end: palette.colors),
      duration: isStill ? Duration.zero : fadeDuration,
      curve: Curves.easeInOut,
      builder: (_, colors, child) => SkySurface(colors, child: child!),
      child: child,
    );
  }
}

/// Full-screen pages side by side, each in the colours of its palette. They
/// share one background, whose colour blends while swiping.
class SkyPageView extends StatefulWidget {
  const SkyPageView({
    super.key,
    required this.controller,
    required this.pages,
    this.initialPalette,
    this.onPageChanged,
    this.onSettled,
    required this.itemBuilder,
  });

  final PageController controller;

  /// What identifies each page, and its palette, to which it fades if that
  /// changes.
  final List<(Object, SkyPalette)> pages;

  /// Where the first page fades from when it appears, if anywhere.
  final SkyPalette? initialPalette;
  final ValueChanged<int>? onPageChanged;

  /// Called when only the page at this index is still visible.
  final ValueChanged<int>? onSettled;
  final IndexedWidgetBuilder itemBuilder;

  @override
  State<SkyPageView> createState() => _SkyPageViewState();
}

class _SkyPageViewState extends State<SkyPageView>
    with TickerProviderStateMixin {
  final _fades = <Object, _Fade>{};
  bool _isFirstBuild = true;
  double? _lastPage;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_isFirstBuild && widget.initialPalette != null) {
      _fade(
        widget.pages[widget.controller.initialPage].$1,
        widget.initialPalette!.colors,
      );
    }
    _isFirstBuild = false;
  }

  @override
  void didUpdateWidget(SkyPageView old) {
    super.didUpdateWidget(old);
    final current = Map.fromEntries(
      widget.pages.map((page) => MapEntry(page.$1, page.$2)),
    );
    for (final (id, palette) in old.pages) {
      if (!current.containsKey(id)) {
        _fades.remove(id)?.controller.dispose();
      } else if (current[id] != palette) {
        // From the colours right now, even in the middle of a fade.
        _fade(id, _fades[id]?.towards(palette) ?? palette.colors);
      }
    }
  }

  /// Starts to fade the page [id] from these colours to its palette.
  void _fade(Object id, SkyColors from) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _fades.remove(id)?.controller.dispose();
      return;
    }
    final fade = _fades[id] ??= _Fade(
      AnimationController(vsync: this, duration: SkyPage.fadeDuration),
    );
    fade.from = from;
    fade.controller.forward(from: 0);
  }

  @override
  void dispose() {
    for (final fade in _fades.values) {
      fade.controller.dispose();
    }
    super.dispose();
  }

  double get _page {
    final controller = widget.controller;
    final page = controller.hasClients && controller.position.haveDimensions
        ? controller.page!
        : controller.initialPage.toDouble();
    return page.clamp(0, widget.pages.length - 1);
  }

  SkyColors _colorsAt(int index) {
    final (id, palette) = widget.pages[index];
    return _fades[id]?.towards(palette) ?? palette.colors;
  }

  bool _onScrollEnd(ScrollEndNotification notification) {
    if (notification.depth == 0 && widget.onSettled != null) {
      // This can happen during the layout, where nothing may change.
      Future.microtask(() {
        if (mounted) widget.onSettled!(_page.round());
      });
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([
        widget.controller,
        for (final fade in _fades.values) fade.controller,
      ]),
      builder: (_, child) {
        final page = _page;
        final jumps = (page - (_lastPage ?? page)).abs() > 0.5;
        _lastPage = page;
        return SkySurface(
          SkyColors.lerp(
            _colorsAt(page.floor()),
            _colorsAt(page.ceil()),
            page - page.floor(),
          ),
          jumps: jumps,
          child: child!,
        );
      },
      child: NotificationListener<ScrollEndNotification>(
        onNotification: _onScrollEnd,
        child: PageView.builder(
          controller: widget.controller,
          onPageChanged: widget.onPageChanged,
          itemCount: widget.pages.length,
          itemBuilder: widget.itemBuilder,
        ),
      ),
    );
  }
}

class _Fade {
  _Fade(this.controller);

  final AnimationController controller;
  late SkyColors from;

  SkyColors towards(SkyPalette palette) => SkyColors.lerp(
    from,
    palette.colors,
    Curves.easeInOut.transform(controller.value),
  );
}

/// The background, and the theme for the text on it.
class SkySurface extends StatelessWidget {
  const SkySurface(
    this.colors, {
    super.key,
    this.jumps = false,
    required this.child,
  });

  /// How long the text takes to change between dark and light. Short, as it is
  /// hard to read halfway.
  static const _textDuration = Duration(milliseconds: 350);

  final SkyColors colors;

  /// Whether the colours just changed at once, so the text has to as well.
  final bool jumps;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder(
    tween: Tween<double>(end: colors.hasLightText ? 1 : 0),
    duration: jumps || MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : _textDuration,
    curve: Curves.easeInOut,
    builder: (_, amount, child) =>
        _Colored(colors: colors.withLightText(amount), child: child!),
    child: Stack(
      children: [
        const Positioned.fill(child: _Tint()),
        child,
      ],
    ),
  );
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
