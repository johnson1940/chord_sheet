import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Two fingers on [child] moving apart or together: [onScale] gets how many
/// times further apart they are than when they touched down (2 = twice as
/// far, 0.5 = half), and [onStart] is called as they touch down.
///
/// Fingers count anywhere over [child], not only on its letters. Taps and
/// one-finger scrolling go on as usual. While two fingers are down, the
/// scroll view around [child] (if any) holds still, and scrolls so the text
/// between the fingers stays under them as it grows or shrinks.
///
/// A trackpad pinch, and the mouse wheel with Ctrl (or ⌘) held, zoom too.
///
/// [onPinching] says when a pinch starts and ends, e.g. to hold a list
/// still meanwhile when [PinchZoom] is around the list rather than inside
/// it.
class PinchZoom extends StatefulWidget {
  final Widget child;
  final VoidCallback onStart;
  final ValueChanged<double> onScale;
  final ValueChanged<bool>? onPinching;

  const PinchZoom({
    super.key,
    required this.child,
    required this.onStart,
    required this.onScale,
    this.onPinching,
  });

  @override
  State<PinchZoom> createState() => _PinchZoomState();
}

class _PinchZoomState extends State<PinchZoom> {
  /// Fingers down over the child, by pointer.
  final _pointers = <int, Offset>{};

  /// How far apart the fingers were as the pinch started; null when not
  /// pinching.
  double? _from;

  /// Keeps the scroll view still during the pinch.
  ScrollHoldController? _hold;

  /// Between the fingers, on screen.
  Offset _focal = Offset.zero;

  /// Where the text between the fingers was as the pinch started, as a
  /// fraction of [child]'s height.
  double? _anchor;
  bool _anchorPending = false;

  /// A trackpad gesture has started but not yet zoomed (it may be a scroll).
  bool _trackpad = false;

  // Every finger on the screen is seen through a global route, not hit
  // testing: once one finger is down, a scroll view around the child stops
  // passing further touches to it, so the second finger of a pinch would
  // never arrive.
  @override
  void initState() {
    super.initState();
    GestureBinding.instance.pointerRouter.addGlobalRoute(_route);
  }

  @override
  void dispose() {
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_route);
    _hold?.cancel();
    super.dispose();
  }

  void _route(PointerEvent e) {
    if (e is PointerDownEvent) {
      if (_isOverChild(e.position)) _pointer(e);
    } else if (_pointers.containsKey(e.pointer) &&
        (e is PointerMoveEvent ||
            e is PointerUpEvent ||
            e is PointerCancelEvent)) {
      _pointer(e);
    }
  }

  /// Whether a finger at [position] is on the child where it shows (inside
  /// the scroll view around it, if any), on the screen in front.
  bool _isOverChild(Offset position) {
    if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? true)) return false;
    final box = _box;
    if (box == null || !box.size.contains(box.globalToLocal(position))) {
      return false;
    }
    final viewport = Scrollable.maybeOf(context)?.context.findRenderObject();
    return viewport is! RenderBox ||
        !viewport.hasSize ||
        viewport.size.contains(viewport.globalToLocal(position));
  }

  ScrollPosition? get _position =>
      Scrollable.maybeOf(context, axis: Axis.vertical)?.position;

  RenderBox? get _box {
    final box = context.findRenderObject();
    return box is RenderBox && box.hasSize ? box : null;
  }

  // ----------------------------------------------------------- touch

  void _pointer(PointerEvent e) {
    if (e is PointerDownEvent || e is PointerMoveEvent) {
      _pointers[e.pointer] = e.position;
    } else {
      _pointers.remove(e.pointer);
    }
    if (_pointers.length != 2) {
      if (_from != null) _end();
      return;
    }
    final [a, b] = _pointers.values.toList();
    final distance = (a - b).distance;
    _focal = (a + b) / 2;
    if (_from == null) {
      _begin(distance);
    } else if (_from! > 0) {
      _scale(distance / _from!);
    }
  }

  void _begin(double distance) {
    _from = distance;
    // Stops a scroll the fingers may have started, until they lift.
    _hold = _position?.hold(() {});
    final box = _box;
    _anchor = box == null || box.size.height <= 0
        ? null
        : box.globalToLocal(_focal).dy / box.size.height;
    widget.onStart();
    widget.onPinching?.call(true);
  }

  void _scale(double scale) {
    widget.onScale(scale);
    _keepAnchor();
  }

  void _end() {
    _from = null;
    _anchor = null;
    _hold?.cancel();
    _hold = null;
    widget.onPinching?.call(false);
  }

  /// After the next layout, scrolls so the text that was between the
  /// fingers is between them again.
  void _keepAnchor() {
    if (_anchorPending || _anchor == null) return;
    _anchorPending = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _anchorPending = false;
      if (!mounted) return;
      final position = _position;
      final box = _box;
      final anchor = _anchor;
      if (position == null || box == null || anchor == null) {
        return;
      }
      if (position.axisDirection != AxisDirection.down) return;
      final fingers = box.globalToLocal(_focal).dy;
      final text = anchor * box.size.height;
      final by = text - fingers;
      if (by.abs() < 0.5) return;
      position.jumpTo(
        (position.pixels + by).clamp(
          position.minScrollExtent,
          position.maxScrollExtent,
        ),
      );
    });
  }

  // -------------------------------------------------------- trackpad

  void _panZoomStart(PointerPanZoomStartEvent e) {
    _trackpad = true;
    _focal = e.position;
  }

  void _panZoomUpdate(PointerPanZoomUpdateEvent e) {
    if (!_trackpad) return;
    _focal = e.position + e.pan;
    // Two fingers sliding together scroll; only spreading them zooms.
    if (_from == null) {
      if ((e.scale - 1).abs() < 0.02) return;
      _begin(1);
    }
    _scale(e.scale);
  }

  void _panZoomEnd(PointerPanZoomEndEvent e) {
    _trackpad = false;
    if (_from != null) _end();
  }

  // -------------------------------------------- Ctrl + mouse wheel

  void _signal(PointerSignalEvent e) {
    final keys = HardwareKeyboard.instance;
    final factor = switch (e) {
      PointerScaleEvent(:final scale) => scale,
      PointerScrollEvent(:final scrollDelta)
          when keys.isControlPressed || keys.isMetaPressed =>
        math.exp(-scrollDelta.dy / 300),
      _ => null,
    };
    if (factor == null) return;
    // Claimed, so the page doesn't scroll as well.
    GestureBinding.instance.pointerSignalResolver.register(e, (_) {
      widget.onStart();
      widget.onScale(factor);
    });
  }

  @override
  Widget build(BuildContext context) => Listener(
    // Fingers come through _route; this is for trackpads and the wheel,
    // anywhere over the child.
    behavior: HitTestBehavior.translucent,
    onPointerPanZoomStart: _panZoomStart,
    onPointerPanZoomUpdate: _panZoomUpdate,
    onPointerPanZoomEnd: _panZoomEnd,
    onPointerSignal: _signal,
    child: widget.child,
  );
}
