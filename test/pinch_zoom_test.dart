// Zooming as people really do it: fingers anywhere over the song (between
// words, past the end of a line), moving at an angle, inside a scroll view.

import 'package:chord_sheet/chord_sheet.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// A long song: short lines with lots of space after them, and chords
/// typed above the words with space between them.
final song = [for (var i = 0; i < 40; i++) 'G        C\nLine $i'].join('\n');

void main() {
  late ScrollController scroll;
  late List<double> sizes;

  Future<void> pumpSong(WidgetTester tester, {Widget? child}) async {
    tester.view.physicalSize = const Size(1080, 2340); // 360 x 780
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    scroll = ScrollController(initialScrollOffset: 600);
    addTearDown(scroll.dispose);
    sizes = [];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            controller: scroll,
            padding: const EdgeInsets.all(16),
            child:
                child ??
                ChordSheetView(song: song, onFontSizeChanged: sizes.add),
          ),
        ),
      ),
    );
  }

  /// The line of words nearest [y] on screen.
  String lineAt(WidgetTester tester, double y) {
    final lines = find.textContaining(RegExp(r'^Line \d+')).hitTestable();
    String? best;
    var bestDistance = double.infinity;
    for (final e in lines.evaluate()) {
      final text = (e.widget as Text).data!;
      final d = (tester.getCenter(find.text(text)).dy - y).abs();
      if (d < bestDistance) (best, bestDistance) = (text, d);
    }
    return best!;
  }

  /// Two fingers [spread] apart around [at], moving apart along [dir] by
  /// [by] each.
  Future<void> pinch(
    WidgetTester tester,
    Offset at,
    Offset dir, {
    double spread = 80,
    double by = 80,
  }) async {
    final a = await tester.startGesture(at - dir * spread / 2, pointer: 7);
    await tester.pump(const Duration(milliseconds: 40));
    final b = await tester.startGesture(at + dir * spread / 2, pointer: 8);
    const steps = 10;
    for (var i = 0; i < steps; i++) {
      await a.moveBy(-dir * (by / steps));
      await b.moveBy(dir * (by / steps));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await a.up();
    await b.up();
    await tester.pumpAndSettle();
  }

  for (final (name, dir) in [
    ('sideways', Offset(1, 0)),
    ('at an angle', Offset(0.6, 0.8)),
    ('up and down', Offset(0, 1)),
  ]) {
    testWidgets('pinching $name in empty space zooms, around the fingers', (
      tester,
    ) async {
      await pumpSong(tester);
      // Right of the short lines: no letters under the fingers.
      const at = Offset(250, 400);
      final line = lineAt(tester, at.dy);

      await pinch(tester, at, dir);

      expect(sizes.last, greaterThan(24), reason: 'it zoomed');
      // The line that was between the fingers is still there.
      expect(
        (tester.getCenter(find.text(line)).dy - at.dy).abs(),
        lessThan(30),
        reason: '$line stayed under the fingers',
      );
    });
  }

  testWidgets('pinching in makes it smaller, down to the least', (
    tester,
  ) async {
    await pumpSong(tester);
    final a = await tester.startGesture(const Offset(80, 400), pointer: 1);
    final b = await tester.startGesture(const Offset(280, 400), pointer: 2);
    await a.moveBy(const Offset(90, 0));
    await b.moveBy(const Offset(-90, 0));
    await tester.pump();
    await a.up();
    await b.up();
    await tester.pump();
    expect(sizes.last, 12);
  });

  testWidgets('sizes go in half-point steps', (tester) async {
    await pumpSong(tester);
    await pinch(tester, const Offset(250, 400), const Offset(1, 0), by: 13);
    expect(sizes, isNotEmpty);
    for (final s in sizes) {
      expect(s * 2, (s * 2).roundToDouble());
    }
  });

  testWidgets('one finger still scrolls, and a tap is still a tap', (
    tester,
  ) async {
    final tapped = <String>[];
    await pumpSong(
      tester,
      child: ChordSheetView(song: song, onChordTap: tapped.add),
    );
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();
    expect(scroll.offset, greaterThan(700));

    await tester.tap(find.text('C').hitTestable().first);
    expect(tapped, ['C']);
  });

  testWidgets('Ctrl + mouse wheel zooms, and doesn\'t scroll', (tester) async {
    await pumpSong(tester);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    tester.binding.handlePointerEvent(
      const PointerScrollEvent(
        position: Offset(200, 400),
        scrollDelta: Offset(0, -120),
      ),
    );
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump();
    expect(sizes.last, greaterThan(18));
    expect(scroll.offset, 600);

    // Without Ctrl the wheel scrolls, as usual.
    tester.binding.handlePointerEvent(
      const PointerScrollEvent(
        position: Offset(200, 400),
        scrollDelta: Offset(0, 120),
      ),
    );
    await tester.pump();
    expect(scroll.offset, greaterThan(600));
  });

  testWidgets('a trackpad pinch zooms; a two-finger slide scrolls', (
    tester,
  ) async {
    await pumpSong(tester);
    final pad = await tester.createGesture(kind: PointerDeviceKind.trackpad);
    await pad.panZoomStart(const Offset(200, 400));
    await pad.panZoomUpdate(const Offset(200, 400), scale: 1.5);
    await tester.pump();
    await pad.panZoomEnd();
    await tester.pumpAndSettle();
    expect(sizes.last, 27);

    final slide = await tester.createGesture(kind: PointerDeviceKind.trackpad);
    await slide.panZoomStart(const Offset(200, 400));
    await slide.panZoomUpdate(
      const Offset(200, 400),
      pan: const Offset(0, -150),
    );
    await tester.pump();
    await slide.panZoomEnd();
    await tester.pumpAndSettle();
    expect(sizes.last, 27, reason: 'a slide does not zoom');
  });

  testWidgets('a pinch on a sheet in front of the song leaves it be', (
    tester,
  ) async {
    await pumpSong(tester);
    showModalBottomSheet<void>(
      context: tester.element(find.byType(ChordSheetView)),
      builder: (_) => const SizedBox(height: 500, child: Text('In front')),
    );
    await tester.pumpAndSettle();
    await pinch(tester, const Offset(200, 600), const Offset(1, 0));
    expect(sizes, isEmpty);
  });

  testWidgets('the editor zooms the same way', (tester) async {
    final text = TextEditingController(text: song);
    addTearDown(text.dispose);
    await pumpSong(tester, child: ChordSheetEditor(controller: text));
    double size() => tester
        .widget<ChordSheetLine>(find.byType(ChordSheetLine).first)
        .fontSize;
    expect(size(), 18);
    await pinch(tester, const Offset(250, 400), const Offset(0.6, 0.8));
    expect(size(), greaterThan(24));
  });
}
