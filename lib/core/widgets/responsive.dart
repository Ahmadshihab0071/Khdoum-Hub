import 'package:flutter/material.dart';

class Responsive {
  Responsive._();

  static const double mobileBreakpoint = 600;
  static const double tabletBreakpoint = 1000;

  /// Side-by-side detail / map layouts from this width up.
  static const double splitLayoutBreakpoint = 700;

  static double width(BuildContext context) => MediaQuery.sizeOf(context).width;

  static double height(BuildContext context) =>
      MediaQuery.sizeOf(context).height;

  static bool isMobile(BuildContext context) =>
      width(context) < mobileBreakpoint;

  static bool isTablet(BuildContext context) {
    final w = width(context);
    return w >= mobileBreakpoint && w < tabletBreakpoint;
  }

  static bool isDesktop(BuildContext context) =>
      width(context) >= tabletBreakpoint;

  /// True when a two-pane (detail + map) layout should be used.
  static bool useSplitLayout(BuildContext context) =>
      width(context) >= splitLayoutBreakpoint;

  static bool isCompactWidth(BuildContext context) =>
      width(context) < 400;

  static int gridColumnCount(BuildContext context) {
    if (isDesktop(context)) return 3;
    if (isTablet(context)) return 2;
    return 1;
  }

  static double contentMaxWidth(BuildContext context) {
    if (isDesktop(context)) return 1200;
    if (isTablet(context)) return 900;
    return double.infinity;
  }

  static EdgeInsets pagePadding(BuildContext context) {
    if (isDesktop(context)) {
      return const EdgeInsets.symmetric(horizontal: 48, vertical: 32);
    }
    if (isTablet(context)) {
      return const EdgeInsets.symmetric(horizontal: 28, vertical: 20);
    }
    return const EdgeInsets.symmetric(horizontal: 16, vertical: 16);
  }

  /// Horizontal padding for cream-branded map/detail screens.
  static EdgeInsets chromePadding(BuildContext context) {
    if (isMobile(context)) {
      return const EdgeInsets.fromLTRB(12, 0, 12, 12);
    }
    if (isTablet(context)) {
      return const EdgeInsets.fromLTRB(16, 0, 16, 16);
    }
    return const EdgeInsets.fromLTRB(16, 0, 16, 16);
  }

  /// Left panel width for shipment detail split layout.
  static double detailPanelWidth(double maxWidth) {
    if (maxWidth >= tabletBreakpoint) return 420;
    if (maxWidth >= 850) return 360;
    return (maxWidth * 0.42).clamp(280.0, 360.0);
  }

  /// Map height when stacked under the detail panel on phones.
  static double stackedMapHeight(BuildContext context) {
    final h = height(context);
    if (isCompactWidth(context)) return (h * 0.38).clamp(240.0, 320.0);
    return (h * 0.42).clamp(280.0, 420.0);
  }

  static double headerTitleSize(BuildContext context) {
    if (isMobile(context)) return 18;
    if (isTablet(context)) return 22;
    return 24;
  }

  static double logoSize(BuildContext context) {
    if (isMobile(context)) return 36;
    return 44;
  }
}
