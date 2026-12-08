// Lets the package work in apps still built with package:flutter/material.dart
// as well as in apps that have moved to package:material_ui.
//
// The two are separate copies of Material: a Theme, Material or
// ScaffoldMessenger from one is not seen by widgets of the other. The
// package is built with material_ui, so in an app on flutter/material.dart
// it would ignore the app's theme, and its text fields and buttons would
// fail for want of a material_ui Material. The helpers here find whichever
// one the app uses and bridge to it.
//
// When Flutter removes package:flutter/material.dart, delete this file's
// legacy half: sheetThemeOf becomes Theme.of, MaterialCompat returns its
// child, and showSheetSnackBar uses ScaffoldMessenger.of.

// ignore: deprecated_member_use
import 'package:flutter/material.dart' as legacy;
import 'package:material_ui/material_ui.dart';

enum _ThemeKind { materialUi, legacy, none }

/// Which Material the nearest theme above [context] comes from.
_ThemeKind _nearestTheme(BuildContext context) {
  var kind = _ThemeKind.none;
  context.visitAncestorElements((element) {
    final widget = element.widget;
    if (widget is Theme) {
      kind = _ThemeKind.materialUi;
      return false;
    }
    if (widget is legacy.Theme) {
      kind = _ThemeKind.legacy;
      return false;
    }
    return true;
  });
  return kind;
}

final _converted = Expando<ThemeData>('chord_sheet material_ui theme');

/// The app's theme as material_ui [ThemeData], whichever Material the app
/// uses. Use it in place of [Theme.of] everywhere in the package.
ThemeData sheetThemeOf(BuildContext context) =>
    switch (_nearestTheme(context)) {
      _ThemeKind.legacy => _fromLegacy(legacy.Theme.of(context)),
      _ => Theme.of(context),
    };

ThemeData _fromLegacy(legacy.ThemeData t) => _converted[t] ??= () {
  final s = t.colorScheme;
  TextTheme text(legacy.TextTheme x) => TextTheme(
    displayLarge: x.displayLarge,
    displayMedium: x.displayMedium,
    displaySmall: x.displaySmall,
    headlineLarge: x.headlineLarge,
    headlineMedium: x.headlineMedium,
    headlineSmall: x.headlineSmall,
    titleLarge: x.titleLarge,
    titleMedium: x.titleMedium,
    titleSmall: x.titleSmall,
    bodyLarge: x.bodyLarge,
    bodyMedium: x.bodyMedium,
    bodySmall: x.bodySmall,
    labelLarge: x.labelLarge,
    labelMedium: x.labelMedium,
    labelSmall: x.labelSmall,
  );
  return ThemeData(
    brightness: t.brightness,
    platform: t.platform,
    visualDensity: VisualDensity(
      horizontal: t.visualDensity.horizontal,
      vertical: t.visualDensity.vertical,
    ),
    materialTapTargetSize: MaterialTapTargetSize.values.byName(
      t.materialTapTargetSize.name,
    ),
    colorScheme: ColorScheme(
      brightness: s.brightness,
      primary: s.primary,
      onPrimary: s.onPrimary,
      primaryContainer: s.primaryContainer,
      onPrimaryContainer: s.onPrimaryContainer,
      primaryFixed: s.primaryFixed,
      primaryFixedDim: s.primaryFixedDim,
      onPrimaryFixed: s.onPrimaryFixed,
      onPrimaryFixedVariant: s.onPrimaryFixedVariant,
      secondary: s.secondary,
      onSecondary: s.onSecondary,
      secondaryContainer: s.secondaryContainer,
      onSecondaryContainer: s.onSecondaryContainer,
      secondaryFixed: s.secondaryFixed,
      secondaryFixedDim: s.secondaryFixedDim,
      onSecondaryFixed: s.onSecondaryFixed,
      onSecondaryFixedVariant: s.onSecondaryFixedVariant,
      tertiary: s.tertiary,
      onTertiary: s.onTertiary,
      tertiaryContainer: s.tertiaryContainer,
      onTertiaryContainer: s.onTertiaryContainer,
      tertiaryFixed: s.tertiaryFixed,
      tertiaryFixedDim: s.tertiaryFixedDim,
      onTertiaryFixed: s.onTertiaryFixed,
      onTertiaryFixedVariant: s.onTertiaryFixedVariant,
      error: s.error,
      onError: s.onError,
      errorContainer: s.errorContainer,
      onErrorContainer: s.onErrorContainer,
      surface: s.surface,
      onSurface: s.onSurface,
      surfaceDim: s.surfaceDim,
      surfaceBright: s.surfaceBright,
      surfaceContainerLowest: s.surfaceContainerLowest,
      surfaceContainerLow: s.surfaceContainerLow,
      surfaceContainer: s.surfaceContainer,
      surfaceContainerHigh: s.surfaceContainerHigh,
      surfaceContainerHighest: s.surfaceContainerHighest,
      onSurfaceVariant: s.onSurfaceVariant,
      outline: s.outline,
      outlineVariant: s.outlineVariant,
      shadow: s.shadow,
      scrim: s.scrim,
      inverseSurface: s.inverseSurface,
      onInverseSurface: s.onInverseSurface,
      inversePrimary: s.inversePrimary,
      surfaceTint: s.surfaceTint,
    ),
    textTheme: text(t.textTheme),
    primaryTextTheme: text(t.primaryTextTheme),
    iconTheme: t.iconTheme,
    primaryIconTheme: t.primaryIconTheme,
    canvasColor: t.canvasColor,
    cardColor: t.cardColor,
    disabledColor: t.disabledColor,
    dividerColor: t.dividerColor,
    focusColor: t.focusColor,
    highlightColor: t.highlightColor,
    hintColor: t.hintColor,
    hoverColor: t.hoverColor,
    scaffoldBackgroundColor: t.scaffoldBackgroundColor,
    shadowColor: t.shadowColor,
    splashColor: t.splashColor,
  );
}();

/// Wraps package widgets built from material_ui widgets (text fields,
/// buttons, ink) so they work in an app built with flutter/material.dart:
/// it gives them a material_ui [Material], the app's theme converted to
/// material_ui, and material_ui's text strings if the app has none. In an
/// app on material_ui it only returns [child].
class MaterialCompat extends StatelessWidget {
  final Widget child;

  const MaterialCompat({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    if (_nearestTheme(context) != _ThemeKind.legacy) return child;
    Widget out = Material(type: MaterialType.transparency, child: child);
    final hasStrings =
        Localizations.of<MaterialLocalizations>(
          context,
          MaterialLocalizations,
        ) !=
        null;
    if (!hasStrings) {
      out = Localizations.override(
        context: context,
        delegates: const [DefaultMaterialLocalizations.delegate],
        child: out,
      );
    }
    return Theme(data: sheetThemeOf(context), child: out);
  }
}

/// Shows a snack bar with the app's own [ScaffoldMessenger], whichever
/// Material the app uses. Does nothing if there is none.
void showSheetSnackBar(
  BuildContext context, {
  required String message,
  String? actionLabel,
  VoidCallback? onAction,
}) {
  if (ScaffoldMessenger.maybeOf(context) case final messenger?) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          action: actionLabel == null
              ? null
              : SnackBarAction(
                  label: actionLabel,
                  onPressed: onAction ?? () {},
                ),
        ),
      );
  } else if (legacy.ScaffoldMessenger.maybeOf(context) case final messenger?) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        legacy.SnackBar(
          content: Text(message),
          action: actionLabel == null
              ? null
              : legacy.SnackBarAction(
                  label: actionLabel,
                  onPressed: onAction ?? () {},
                ),
        ),
      );
  }
}
