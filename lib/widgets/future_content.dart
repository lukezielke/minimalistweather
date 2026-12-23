import 'package:flutter/material.dart';

import '../animations/widget_dot_fade.dart';

/// Shows [builder]'s widget once [future] completes, a loading indicator until
/// then, and the error message if it fails.
class FutureContent<T extends Object> extends StatelessWidget {
  const FutureContent({super.key, required this.future, required this.builder});

  final Future<T> future;
  final Widget Function(T data) builder;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.data case final data?) return builder(data);
        if (snapshot.hasError) return Text('${snapshot.error}');
        return const WidgetDotFade();
      },
    );
  }
}
