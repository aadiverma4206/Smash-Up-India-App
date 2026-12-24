import 'package:flutter/material.dart';

enum DeviceType { mobile, tablet, desktop }

class ResponsiveBuilder extends StatelessWidget {
  final Widget Function(BuildContext context, DeviceType deviceType) builder;

  const ResponsiveBuilder({super.key, required this.builder});

  static DeviceType getDeviceType(MediaQueryData mediaQuery) {
    final width = mediaQuery.size.width;
    if (width >= 1024) return DeviceType.desktop;
    if (width >= 600) return DeviceType.tablet;
    return DeviceType.mobile;
  }

  static bool isTablet(BuildContext context) {
    return getDeviceType(MediaQuery.of(context)) == DeviceType.tablet;
  }

  static bool isDesktop(BuildContext context) {
    return getDeviceType(MediaQuery.of(context)) == DeviceType.desktop;
  }

  static bool isMobile(BuildContext context) {
    return getDeviceType(MediaQuery.of(context)) == DeviceType.mobile;
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final deviceType = getDeviceType(mediaQuery);
    return builder(context, deviceType);
  }
}

/// A responsive container that constrains content to a maximum readable width on tablet/desktop
/// and centers it horizontally, preventing stretched layouts on large screens.
class ResponsiveCenter extends StatelessWidget {
  final Widget child;
  final double maxFormWidth;
  final double maxDashboardWidth;
  final bool isDashboard;
  final EdgeInsetsGeometry? padding;

  const ResponsiveCenter({
    super.key,
    required this.child,
    this.maxFormWidth = 650.0,
    this.maxDashboardWidth = 1150.0,
    this.isDashboard = false,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final deviceType = ResponsiveBuilder.getDeviceType(mediaQuery);
    final maxWidth = isDashboard ? maxDashboardWidth : maxFormWidth;

    EdgeInsets defaultPadding;
    switch (deviceType) {
      case DeviceType.desktop:
        defaultPadding = const EdgeInsets.symmetric(horizontal: 32.0);
        break;
      case DeviceType.tablet:
        defaultPadding = const EdgeInsets.symmetric(horizontal: 24.0);
        break;
      case DeviceType.mobile:
        defaultPadding = EdgeInsets.zero;
        break;
    }

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(
          padding: padding ?? defaultPadding,
          child: child,
        ),
      ),
    );
  }
}

/// A responsive layout widget that automatically stacks children vertically on mobile
/// and horizontally in a row on tablet/desktop.
class ResponsiveRowColumn extends StatelessWidget {
  final List<Widget> children;
  final MainAxisAlignment mainAxisAlignment;
  final CrossAxisAlignment crossAxisAlignment;
  final double spacing;

  const ResponsiveRowColumn({
    super.key,
    required this.children,
    this.mainAxisAlignment = MainAxisAlignment.start,
    this.crossAxisAlignment = CrossAxisAlignment.center,
    this.spacing = 16.0,
  });

  @override
  Widget build(BuildContext context) {
    return ResponsiveBuilder(
      builder: (context, deviceType) {
        if (deviceType == DeviceType.mobile) {
          return Column(
            mainAxisAlignment: mainAxisAlignment,
            crossAxisAlignment: crossAxisAlignment,
            children: _buildWithSpacing(children, isRow: false),
          );
        } else {
          return Row(
            mainAxisAlignment: mainAxisAlignment,
            crossAxisAlignment: crossAxisAlignment,
            children: _buildWithSpacing(children, isRow: true),
          );
        }
      },
    );
  }

  List<Widget> _buildWithSpacing(List<Widget> items, {required bool isRow}) {
    if (items.isEmpty) return [];
    final spacedList = <Widget>[];
    for (int i = 0; i < items.length; i++) {
      if (isRow && items[i] is! Expanded && items[i] is! Flexible) {
        spacedList.add(Expanded(child: items[i]));
      } else {
        spacedList.add(items[i]);
      }
      if (i < items.length - 1) {
        spacedList.add(
          isRow ? SizedBox(width: spacing) : SizedBox(height: spacing),
        );
      }
    }
    return spacedList;
  }
}

/// Helper method to calculate optimal Grid crossAxisCount for mobile, tablet, and desktop.
int getResponsiveCrossAxisCount(BuildContext context,
    {int mobile = 1, int tablet = 2, int desktop = 3}) {
  final deviceType = ResponsiveBuilder.getDeviceType(MediaQuery.of(context));
  switch (deviceType) {
    case DeviceType.desktop:
      return desktop;
    case DeviceType.tablet:
      return tablet;
    case DeviceType.mobile:
      return mobile;
  }
}
