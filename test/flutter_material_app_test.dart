// Apps that haven't moved to material_ui yet, built with
// package:flutter/material.dart: the package's widgets must work there too,
// and follow that app's theme.

// ignore_for_file: deprecated_member_use
import 'package:chord_sheet/chord_sheet.dart';
import 'package:flutter/material.dart' as legacy;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' as material_ui;

final redTheme = legacy.ThemeData(colorSchemeSeed: legacy.Colors.red);
final darkTheme = legacy.ThemeData(
  colorSchemeSeed: legacy.Colors.red,
  brightness: legacy.Brightness.dark,
);

/// [child] in an app built only with package:flutter/material.dart.
Future<void> pumpLegacyApp(
  WidgetTester tester,
  Widget child, {
  legacy.ThemeData? theme,
}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.8;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    legacy.MaterialApp(
      theme: theme ?? redTheme,
      home: legacy.Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: child,
        ),
      ),
    ),
  );
}

Color? colorOf(WidgetTester tester, String text) =>
    tester.widget<Text>(find.text(text).first).style?.color;

void main() {
  testWidgets('ChordSheetView follows the app\'s theme', (tester) async {
    await pumpLegacyApp(tester, const ChordSheetView(song: '[G]Hello'));
    expect(tester.takeException(), isNull);
    expect(colorOf(tester, 'G '), redTheme.colorScheme.secondary);
  });

  testWidgets('and changes with it, e.g. to dark', (tester) async {
    await pumpLegacyApp(tester, const ChordSheetView(song: '[G]Hello'));
    await pumpLegacyApp(
      tester,
      const ChordSheetView(song: '[G]Hello'),
      theme: darkTheme,
    );
    await tester.pumpAndSettle(); // the theme animates
    expect(colorOf(tester, 'G '), darkTheme.colorScheme.secondary);
  });

  testWidgets('chords typed above the words too', (tester) async {
    await pumpLegacyApp(
      tester,
      const ChordSheetView(song: 'G        C\nAmazing grace'),
    );
    expect(tester.takeException(), isNull);
    expect(colorOf(tester, 'G'), redTheme.colorScheme.secondary);
  });

  testWidgets('ChordSheetEditor: open a line, type, delete and undo', (
    tester,
  ) async {
    final song = TextEditingController(text: 'G        C\nAmazing grace');
    addTearDown(song.dispose);
    await pumpLegacyApp(tester, ChordSheetEditor(controller: song));
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const ValueKey('line 0')));
    await tester.pumpAndSettle();
    final box = find.byType(material_ui.TextField);
    expect(box, findsOneWidget);
    await tester.enterText(box, 'G        C\nAmazing grace, how sweet');
    expect(song.text, 'G        C\nAmazing grace, how sweet');

    // The box's buttons take the app's colours.
    final done = tester.widget<Text>(find.text('Done'));
    final doneColor = DefaultTextStyle.of(tester.element(find.text('Done')))
        .style
        .color;
    expect(done.data, 'Done');
    expect(doneColor, redTheme.colorScheme.onSecondaryContainer);

    // Deleting shows the app's own snack bar, whose Undo brings it back.
    await tester.tap(find.byTooltip('Delete this line'));
    await tester.pumpAndSettle();
    expect(song.text, isEmpty);
    expect(find.byType(legacy.SnackBar), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(song.text, 'G        C\nAmazing grace, how sweet');
    expect(tester.takeException(), isNull);
  });

  testWidgets('ChordSheetEditor: an empty song, tap to start typing', (
    tester,
  ) async {
    final song = TextEditingController();
    addTearDown(song.dispose);
    await pumpLegacyApp(tester, ChordSheetEditor(controller: song));
    expect(tester.takeException(), isNull);
  });

  testWidgets('ChordTextController in the app\'s own TextField', (
    tester,
  ) async {
    final song = ChordTextController(text: '[G]Hello');
    addTearDown(song.dispose);
    await pumpLegacyApp(
      tester,
      legacy.TextField(controller: song, maxLines: null),
    );
    expect(tester.takeException(), isNull);
    final span = song.buildTextSpan(
      context: tester.element(find.byType(legacy.TextField)),
      withComposing: false,
    );
    final colors = <Color?>{};
    span.visitChildren((s) {
      colors.add(s.style?.color);
      return true;
    });
    expect(colors, contains(redTheme.colorScheme.secondary));
  });

  testWidgets('ChordSheetLine and SheetLook in a layout of your own', (
    tester,
  ) async {
    await pumpLegacyApp(
      tester,
      Builder(
        builder: (context) => ChordSheetLine.styled(
          parseChordPro('[D]Hi').single,
          SheetLook.of(
            context,
            const ChordSheetStyle(),
            fontSize: 18,
            asTyped: false,
          ),
        ),
      ),
    );
    expect(colorOf(tester, 'D '), redTheme.colorScheme.secondary);
  });

  testWidgets('material_ui apps still use their own theme', (tester) async {
    final theme = material_ui.ThemeData(
      colorSchemeSeed: material_ui.Colors.green,
    );
    await tester.pumpWidget(
      material_ui.MaterialApp(
        theme: theme,
        home: const material_ui.Scaffold(
          body: ChordSheetView(song: '[G]Hello'),
        ),
      ),
    );
    expect(colorOf(tester, 'G '), theme.colorScheme.secondary);
  });
}
