import 'package:flutter/material.dart';

class ResponsiveUtil {
  static bool isMobile(BuildContext context) =>
      MediaQuery.sizeOf(context).width < 600;

  static bool isTablet(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= 600 &&
      MediaQuery.sizeOf(context).width < 1200;

  static bool isDesktop(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= 1200;

  static bool isLargeTablet(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= 900;

  static double getHorizontalPadding(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width >= 1200) return 28;
    if (width >= 600) return 20;
    return 16;
  }

  static double horizontalPadding(BuildContext context) =>
      getHorizontalPadding(context);

  static double maxContentWidth(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width >= 1400) return 1400;
    if (width >= 960) return 1200;
    return width;
  }
}

class ResponsiveContent extends StatelessWidget {
  final Widget child;
  final bool addHorizontalPadding;
  final double maxWidth;
  final EdgeInsetsGeometry? padding;

  const ResponsiveContent({
    super.key,
    required this.child,
    this.addHorizontalPadding = false,
    this.maxWidth = 1280,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final horizontalPadding = padding ??
        EdgeInsets.symmetric(
          horizontal: addHorizontalPadding
              ? ResponsiveUtil.getHorizontalPadding(context)
              : 0,
        );

    return LayoutBuilder(
      builder: (context, constraints) {
        final contentWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;

        final constrainedWidth =
            contentWidth < maxWidth ? contentWidth : maxWidth;

        return Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: constrainedWidth),
            child: Padding(
              padding: horizontalPadding,
              child: child,
            ),
          ),
        );
      },
    );
  }
}
