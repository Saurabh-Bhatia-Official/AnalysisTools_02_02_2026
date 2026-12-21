import 'package:flutter/widgets.dart';

/// Responsive device layout breakpoints.
enum DeviceScreenType { mobile, tablet, desktop }

abstract final class Responsive {
  static const double mobileMaxWidth = 639;
  static const double tabletMaxWidth = 1099;

  static DeviceScreenType of(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width <= mobileMaxWidth) return DeviceScreenType.mobile;
    if (width <= tabletMaxWidth) return DeviceScreenType.tablet;
    return DeviceScreenType.desktop;
  }

  static bool isMobile(BuildContext context) =>
      of(context) == DeviceScreenType.mobile;

  static bool isTablet(BuildContext context) =>
      of(context) == DeviceScreenType.tablet;

  static bool isDesktop(BuildContext context) =>
      of(context) == DeviceScreenType.desktop;

  static EdgeInsets pagePadding(BuildContext context) {
    return switch (of(context)) {
      DeviceScreenType.mobile => const EdgeInsets.all(16),
      DeviceScreenType.tablet => const EdgeInsets.all(20),
      DeviceScreenType.desktop => const EdgeInsets.all(28),
    };
  }
}
