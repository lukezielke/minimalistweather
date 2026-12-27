import 'dart:async';

import 'package:flutter/material.dart';

/// Fades in its [child] when it first appears, after a [delay].
class Reveal extends StatefulWidget {
  const Reveal({
    super.key,
    this.delay = Duration.zero,
    this.enabled = true,
    required this.child,
  });

  final Duration delay;

  /// If false, the [child] is there from the start.
  final bool enabled;
  final Widget child;

  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
    value: widget.enabled ? 0 : 1,
  );
  late final _opacity = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeInOut,
  );
  Timer? _timer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_timer != null || !widget.enabled) return;
    if (widget.delay == Duration.zero && _isStill) {
      _controller.value = 1;
    } else {
      _timer = Timer(widget.delay, _start);
    }
  }

  bool get _isStill => MediaQuery.disableAnimationsOf(context);

  void _start() => _isStill ? _controller.value = 1 : _controller.forward();

  @override
  void dispose() {
    _timer?.cancel();
    _opacity.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      FadeTransition(opacity: _opacity, child: widget.child);
}
