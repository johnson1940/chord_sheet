import 'package:chord_sheet/chord_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const longChords =
    'G                                        C                                   D\n'
    'Amazing grace how sweet the sound that saved a wretch like me, I once was lost';

/// [ChordSheetEditor] on a phone-sized screen, editing [text].
Future<TextEditingController> pumpEditor(
  WidgetTester tester,
  String text,
) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.8;
  addTearDown(tester.view.reset);
  final controller = TextEditingController(text: text);
  addTearDown(controller.dispose);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: ChordSheetEditor(controller: controller),
        ),
      ),
    ),
  );
  return controller;
}

final box = find.descendant(
  of: find.byType(ChordSheetEditor),
  matching: find.byType(TextField),
);

/// Scrolls [finder] into view, then taps it.
Future<void> tapShown(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shown as the sheet; tap a line to change it', (tester) async {
    const content =
        '{c: Verse}\n'
        'G          C\n'
        'Amazing grace how sweet\n'
        '\n'
        '{c: Chorus}\n'
        '[D]How sweet the [G]sound';
    final song = await pumpEditor(tester, content);

    expect(find.text('VERSE'), findsOneWidget);
    expect(find.text('CHORUS'), findsOneWidget);
    expect(find.byType(ChordSheetLine), findsNWidgets(5));
    expect(find.text('Done'), findsNothing);

    // The chord line and its words open together, as typed.
    await tapShown(tester, find.byKey(const ValueKey('line 1')));
    expect(
      tester.widget<TextField>(box).controller!.text,
      'G          C\nAmazing grace how sweet',
    );
    await tester.enterText(
      box,
      'G          C\nAmazing grace how sweet the sound',
    );
    // Typed straight into the song.
    expect(song.text, contains('how sweet the sound\n'));
    await tapShown(tester, find.text('Done'));
    expect(find.text('Done'), findsNothing);
    expect(find.byType(ChordSheetLine), findsNWidgets(5));

    // A line below the chorus, then one deleted and brought back.
    await tapShown(tester, find.byKey(const ValueKey('line 5')));
    await tapShown(tester, find.text('Line below'));
    await tester.enterText(box, 'That saved a wretch');
    await tapShown(tester, find.text('Done'));
    await tapShown(tester, find.text('That saved a wretch'));
    await tapShown(tester, find.byTooltip('Delete this line'));
    expect(find.text('That saved a wretch'), findsNothing);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('That saved a wretch'), findsOneWidget);

    // Only what was changed is different; spaces kept exactly.
    expect(
      song.text,
      '{c: Verse}\n'
      'G          C\n'
      'Amazing grace how sweet the sound\n'
      '\n'
      '{c: Chorus}\n'
      '[D]How sweet the [G]sound\n'
      'That saved a wretch',
    );
  });

  testWidgets('pinch to zoom', (tester) async {
    await pumpEditor(tester, '[G]Amazing grace\nhow sweet');
    double size() => tester
        .widget<ChordSheetLine>(find.byType(ChordSheetLine).first)
        .fontSize;
    expect(size(), 18);

    final at = tester.getCenter(find.text('how sweet'));
    final a = await tester.startGesture(at - const Offset(40, 0));
    final b = await tester.startGesture(at + const Offset(40, 0), pointer: 2);
    await a.moveBy(const Offset(-40, 0));
    await b.moveBy(const Offset(40, 0));
    await tester.pump();
    await a.up();
    await b.up();
    await tester.pumpAndSettle();
    expect(size(), 36);
  });

  testWidgets('a long line is not wrapped while changed', (tester) async {
    final song = await pumpEditor(tester, longChords);
    await tapShown(tester, find.byType(ChordSheetLine));
    final screen =
        tester.view.physicalSize.width / tester.view.devicePixelRatio;
    expect(tester.getSize(box).width, greaterThan(screen));
    final editable = tester
        .state<EditableTextState>(
          find.descendant(of: box, matching: find.byType(EditableText)),
        )
        .renderEditable;
    final boxes = editable.getBoxesForSelection(
      const TextSelection(baseOffset: 0, extentOffset: longChords.length),
    );
    expect(boxes.map((b) => b.top.round()).toSet(), hasLength(2));
    await tapShown(tester, find.text('Done'));
    expect(song.text, longChords);
  });

  testWidgets('an empty song: tap to start typing', (tester) async {
    final song = await pumpEditor(tester, '');
    await tapShown(tester, find.textContaining('Tap here to type'));
    await tester.enterText(box, 'C       G\nFirst line');
    await tapShown(tester, find.text('Line below'));
    await tester.enterText(box, 'Second line');
    expect(song.text, 'C       G\nFirst line\nSecond line');
  });

  testWidgets('the hint can be changed or left out', (tester) async {
    await pumpEditor(tester, 'Amazing grace');
    expect(find.textContaining('Tap a line to change it'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChordSheetEditor(
            controller: TextEditingController(text: 'Amazing grace'),
            hint: null,
          ),
        ),
      ),
    );
    expect(find.textContaining('Tap a line to change it'), findsNothing);
  });
}
