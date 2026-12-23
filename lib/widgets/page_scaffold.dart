import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// White full-screen page that keeps its content clear of the navigation bar.
///
/// [builder] receives the size available to the page.
class PageScaffold extends StatelessWidget {
  const PageScaffold({super.key, required this.builder});

  final Widget Function(Size size) builder;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          top: false,
          child: LayoutBuilder(
            builder: (context, constraints) => builder(constraints.biggest),
          ),
        ),
      ),
    );
  }
}
