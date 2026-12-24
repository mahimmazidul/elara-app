import 'package:material_ui/material_ui.dart';

/// The width of the left-edge region that can start a back swipe.
const double elaraEdgeBackWidth = 20;

/// A drag must cross this fraction of the window before it counts as a back
/// swipe, even when it was moved slowly.
const double elaraEdgeBackTravelRatio = 0.33;

/// A shorter drag can still go back when it is a deliberate flick.
const double elaraEdgeBackFlickVelocity = 550;
const double elaraEdgeBackMinFlickTravel = 40;

const double _edgeBackSlop = 8;

/// Observes a left-edge horizontal drag without taking the gesture arena away
/// from the page underneath.
///
/// A [GestureDetector] in a 20dp overlay looks like the obvious implementation,
/// but an opaque overlay prevents the scroll view from receiving the pointer at
/// all, and a detector which is disabled at rest cannot start a drag. This
/// listener instead sits around the page and only interprets pointers which
/// began in the edge strip. It does not claim a horizontal or vertical drag:
/// the page's own scroll view (or the root tab PageView) keeps its normal
/// behaviour, while a completed horizontal edge drag can pop the current route.
///
/// The wrapper is useful on both shared page shells and plain pushed screens.
/// On a home route [Navigator.canPop] is false, so the same wrapper is a
/// no-op there.
class ElaraEdgeBackGesture extends StatefulWidget {
  const ElaraEdgeBackGesture({super.key, required this.child});

  final Widget child;

  @override
  State<ElaraEdgeBackGesture> createState() => _ElaraEdgeBackGestureState();
}

class _ElaraEdgeBackGestureState extends State<ElaraEdgeBackGesture> {
  int? _pointer;
  Offset? _start;
  Duration _downTime = Duration.zero;
  double _width = 0;
  bool _directionLocked = false;
  bool _horizontal = false;

  void _reset() {
    _pointer = null;
    _start = null;
    _downTime = Duration.zero;
    _directionLocked = false;
    _horizontal = false;
  }

  void _onPointerDown(PointerDownEvent event) {
    if (_pointer != null) return;
    _width = MediaQuery.sizeOf(context).width;
    if (event.position.dx < 0 || event.position.dx > elaraEdgeBackWidth) {
      return;
    }
    _pointer = event.pointer;
    _start = event.position;
    _downTime = event.timeStamp;
    _directionLocked = false;
    _horizontal = false;
  }

  void _onPointerMove(PointerMoveEvent event) {
    if (event.pointer != _pointer) return;
    final start = _start;
    if (start == null) return;
    final dx = event.position.dx - start.dx;
    final dy = event.position.dy - start.dy;
    if (!_directionLocked &&
        (dx.abs() > _edgeBackSlop || dy.abs() > _edgeBackSlop)) {
      _directionLocked = true;
      // A vertical scroll which starts at the edge must never turn into a
      // back swipe later in the gesture.
      _horizontal = dx > 0 && dx.abs() > dy.abs();
    }
  }

  void _onPointerUp(PointerUpEvent event) {
    if (event.pointer != _pointer) return;
    final start = _start;
    final width = _width;
    if (start == null || width <= 0) {
      _reset();
      return;
    }

    final dx = event.position.dx - start.dx;
    final dy = event.position.dy - start.dy;
    if (!_directionLocked && dx.abs() > _edgeBackSlop) {
      _horizontal = dx > 0 && dx.abs() > dy.abs();
    }
    final elapsed = event.timeStamp - _downTime;
    final velocity = elapsed.inMicroseconds > 0
        ? dx * 1000000 / elapsed.inMicroseconds
        : (dx > elaraEdgeBackMinFlickTravel ? double.infinity : 0.0);
    final travelled = dx >= width * elaraEdgeBackTravelRatio;
    final flicked =
        dx > elaraEdgeBackMinFlickTravel &&
        velocity > elaraEdgeBackFlickVelocity;
    final shouldPop = _horizontal && dx > 0 && (travelled || flicked);
    _reset();

    if (!shouldPop || !mounted) return;
    final navigator = Navigator.of(context);
    if (!navigator.canPop()) return;
    // A sheet or dialog above this page owns the gesture. Do not pop the page
    // underneath it when a pointer happens to be delivered to this listener.
    if (ModalRoute.of(context)?.isCurrent == false) return;
    navigator.maybePop();
  }

  void _onPointerCancel(PointerCancelEvent event) {
    if (event.pointer == _pointer) _reset();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _onPointerDown,
      onPointerMove: _onPointerMove,
      onPointerUp: _onPointerUp,
      onPointerCancel: _onPointerCancel,
      child: widget.child,
    );
  }
}
