import 'package:flutter/widgets.dart';

/// Gives page changes a slightly softer landing than the default spring.
class SoftPageScrollPhysics extends ScrollPhysics {
  const SoftPageScrollPhysics({super.parent});

  @override
  SoftPageScrollPhysics applyTo(ScrollPhysics? ancestor) {
    return SoftPageScrollPhysics(parent: buildParent(ancestor));
  }

  // Originally mass: 20, stiffness: 30, damping: 0.5. Flutter has since
  // corrected its formula for underdamped springs (flutter/flutter#165017),
  // which would make those values oscillate for minutes. These produce the
  // original motion.
  @override
  SpringDescription get spring =>
      const SpringDescription(mass: 1, stiffness: 26.5, damping: 10);
}
