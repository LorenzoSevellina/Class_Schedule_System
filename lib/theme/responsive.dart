import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Screen-size helpers. The whole app switches layout from these breakpoints:
///   phone   < 600   -> top bar + bottom bar + drawer, cards instead of tables
///   tablet  < 1000  -> slim icon rail
///   desktop >= 1000 -> full sidebar
class Responsive {
  static const double phoneMax = 600;
  static const double tabletMax = 1000;

  static double width(BuildContext c) => MediaQuery.sizeOf(c).width;
  static bool isPhone(BuildContext c) => width(c) < phoneMax;
  static bool isTablet(BuildContext c) =>
      width(c) >= phoneMax && width(c) < tabletMax;
  static bool isDesktop(BuildContext c) => width(c) >= tabletMax;

  static EdgeInsets pagePadding(BuildContext c) {
    final w = width(c);
    if (w < phoneMax) return const EdgeInsets.all(14);
    if (w < tabletMax) return const EdgeInsets.all(20);
    return const EdgeInsets.all(24);
  }

  /// A form field width that never overflows a narrow screen.
  static double fieldWidth(BuildContext c, double preferred) {
    final available = width(c) - 84;
    return math.max(160, math.min(preferred, available));
  }
}
