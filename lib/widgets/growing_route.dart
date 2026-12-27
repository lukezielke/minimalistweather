import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

/// Opens a page by growing it out of a row, and shrinks it back when it closes.
class GrowingRoute<T> extends PageRouteBuilder<T> {
  GrowingRoute({
    required WidgetBuilder builder,
    required this.originOf,
    required this.colorOf,
    required bool isStill,
  }) : super(
         pageBuilder: (context, _, _) => builder(context),
         transitionDuration: isStill ? Duration.zero : _duration,
         reverseTransitionDuration: isStill ? Duration.zero : _duration,
       );

  static const _duration = Duration(milliseconds: 420);

  /// How far the page shrinks while the finger still decides.
  static const _maxGestureProgress = 0.4;

  /// The row that the page belongs to, which may change while it is open.
  final RenderBox? Function() originOf;

  /// The background of the page, which covers the row before the text appears.
  final Color Function() colorOf;

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => _BackGestureDetector(
    route: this,
    child: Growth(
      animation: animation,
      originOf: originOf,
      colorOf: colorOf,
      child: child,
    ),
  );

  @override
  void handleUpdateBackGestureProgress({required double progress}) =>
      super.handleUpdateBackGestureProgress(
        progress: 1 - (1 - progress) * _maxGestureProgress,
      );

  /// Closes from where the finger left the page. By default, it would first
  /// jump back to its full size.
  @override
  void handleCommitBackGesture() {
    final navigator = this.navigator;
    if (isCurrent) navigator?.pop();
    navigator?.didStopUserGesture();
  }
}

/// Shows the part of the page that has already grown out of the row.
class Growth extends SingleChildRenderObjectWidget {
  const Growth({
    super.key,
    required this.animation,
    required this.originOf,
    required this.colorOf,
    required super.child,
  });

  final Animation<double> animation;
  final RenderBox? Function() originOf;
  final Color Function() colorOf;

  @override
  RenderGrowth createRenderObject(BuildContext context) =>
      RenderGrowth(animation, originOf, colorOf);

  @override
  void updateRenderObject(BuildContext context, RenderGrowth renderObject) =>
      renderObject
        ..animation = animation
        ..originOf = originOf
        ..colorOf = colorOf;
}

/// Does everything while painting, as only then the row is surely in its place:
/// the page below is not laid out while it is covered.
class RenderGrowth extends RenderProxyBox {
  RenderGrowth(this._animation, this.originOf, this.colorOf);

  RenderBox? Function() originOf;
  Color Function() colorOf;

  Animation<double> get animation => _animation;
  Animation<double> _animation;
  set animation(Animation<double> value) {
    if (value == _animation) return;
    if (attached) {
      _animation.removeListener(markNeedsPaint);
      value.addListener(markNeedsPaint);
    }
    _animation = value;
    markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _animation.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _animation.removeListener(markNeedsPaint);
    super.detach();
  }

  @override
  bool get alwaysNeedsCompositing => true;

  /// The band that the page fills right now.
  Rect get visible {
    final row = originOf();
    final origin = row == null || !row.attached
        ? Rect.fromLTWH(0, size.height / 2, size.width, 0)
        : Rect.fromLTWH(
            0,
            globalToLocal(row.localToGlobal(Offset.zero)).dy,
            size.width,
            row.size.height,
          );
    return Rect.lerp(
      origin,
      Offset.zero & size,
      Curves.easeInOutCubic.transform(_animation.value),
    )!;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final value = _animation.value;
    if (value == 1) return super.paint(context, offset);
    if (value == 0) return;
    final visible = this.visible;
    final cover = const Interval(0, 0.2).transform(value);
    final content = const Interval(0.2, 0.7).transform(value);
    context.pushClipRect(needsCompositing, offset, visible, (context, offset) {
      context.canvas.drawRect(
        visible.shift(offset),
        Paint()..color = colorOf().withValues(alpha: cover),
      );
      if (content == 0) return;
      context.pushOpacity(
        offset + visible.topLeft,
        (content * 255).round(),
        super.paint,
      );
    });
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    if (_animation.value < 1) transform.translateByDouble(0, visible.top, 0, 1);
  }
}

/// Lets the back gesture of Android move the page of [route].
class _BackGestureDetector extends StatefulWidget {
  const _BackGestureDetector({required this.route, required this.child});

  final PageRoute<dynamic> route;
  final Widget child;

  @override
  State<_BackGestureDetector> createState() => _BackGestureDetectorState();
}

class _BackGestureDetectorState extends State<_BackGestureDetector>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  bool handleStartBackGesture(PredictiveBackEvent backEvent) {
    final route = widget.route;
    if (backEvent.isButtonEvent ||
        !route.isCurrent ||
        !route.popGestureEnabled) {
      return false;
    }
    route.handleStartBackGesture(progress: 1);
    return true;
  }

  @override
  void handleUpdateBackGestureProgress(PredictiveBackEvent backEvent) => widget
      .route
      .handleUpdateBackGestureProgress(progress: 1 - backEvent.progress);

  @override
  void handleCancelBackGesture() => widget.route.handleCancelBackGesture();

  @override
  void handleCommitBackGesture() => widget.route.handleCommitBackGesture();

  @override
  Widget build(BuildContext context) => widget.child;
}
