import 'package:flutter/material.dart';

/// Semantic colors for widgets that carry a custom light-mode palette.
abstract final class WorkspacePalette {
  static bool _dark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color canvas(BuildContext context, Color light) =>
      _dark(context) ? Theme.of(context).scaffoldBackgroundColor : light;

  static Color surface(BuildContext context, Color light) =>
      _dark(context) ? Theme.of(context).colorScheme.surface : light;

  static Color field(BuildContext context, Color light) => _dark(context)
      ? Theme.of(context).colorScheme.surfaceContainerHigh
      : light;

  static Color text(BuildContext context, Color light) =>
      _dark(context) ? Theme.of(context).colorScheme.onSurface : light;

  static Color muted(BuildContext context, Color light) =>
      _dark(context) ? Theme.of(context).colorScheme.onSurfaceVariant : light;

  static Color outline(BuildContext context, Color light) =>
      _dark(context) ? Theme.of(context).colorScheme.outlineVariant : light;

  static const lightBorder = Color(0xFFE8EAEE);
  static const lightShadow = Color(0x210F172A);
  static const darkShadow = Color(0x52000000);

  static Color surfaceBorder(BuildContext context) =>
      outline(context, lightBorder);

  static List<BoxShadow> surfaceShadows(BuildContext context) => [
        BoxShadow(
          color: _dark(context) ? darkShadow : lightShadow,
          blurRadius: 14,
          offset: const Offset(0, 4),
        ),
      ];

  static BoxDecoration panel(BuildContext context, {required double radius}) =>
      BoxDecoration(
        color: surface(context, Colors.white),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: surfaceBorder(context)),
        boxShadow: surfaceShadows(context),
      );
}
