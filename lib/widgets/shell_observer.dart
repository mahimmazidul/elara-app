import 'package:flutter/widgets.dart';

/// The redesign's Shell parallax: the root layer (the four tabs) follows the
/// page pushed directly above it, frame by frame. As a page slides in from
/// the right (route enter progress 0 -> 1), the root shifts left by
/// progress * W * 0.26 and dims by progress * 0.16.
///
/// A [NavigatorObserver] feeds that progress here so the root can react to
/// whatever route the Navigator is animating. It tracks the bottom-most
/// user-pushed route (the page directly above the root, the redesign's
/// `stack[0]`) and mirrors its enter animation into [progress].
class ShellNavigatorObserver extends NavigatorObserver {
  ShellNavigatorObserver({required this.progress});

  /// 0 when nothing is pushed over the root; 1 when the page above is in.
  final ValueNotifier<double> progress;

  /// User-pushed routes only; the home route (pushed with
  /// `previousRoute == null`) is excluded so `_stack.first` is the page
  /// directly above the root.
  final List<Route<dynamic>> _stack = <Route<dynamic>>[];
  Route<dynamic>? _tracked;
  VoidCallback? _listener;

  /// The bottom-most route the parallax is allowed to read.
  ///
  /// Not `_stack.first`: a dialog or a bottom sheet is a [PopupRoute], never a
  /// [PageRoute], and [_resync] casts. On a device the first thing opened over
  /// a bare tab is exactly one of those - the log sheet, the date sheet, any
  /// confirm - so the cast threw inside `Navigator.push`, after the navigator
  /// had already begun flushing its history. The app flickered and then went
  /// away, with nothing in the log, because nothing catches it.
  ///
  /// The screenshot harness builds its own `MaterialApp` and never registers
  /// this observer, so no test had ever pushed a modal through it. Skipping
  /// them here is also the right reading of the rule: a sheet is not a page
  /// above the root, so there is nothing for the root to parallax against.
  Route<dynamic>? get _first {
    for (final route in _stack) {
      if (route is PageRoute) return route;
    }
    return null;
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (previousRoute != null) _stack.add(route);
    _resync();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (oldRoute != null) {
      final idx = _stack.indexOf(oldRoute);
      _stack.remove(oldRoute);
      if (newRoute != null && idx >= 0) {
        _stack.insert(idx, newRoute);
      } else if (newRoute != null) {
        _stack.add(newRoute);
      }
    }
    _resync();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _stack.remove(route);
    _resync();
  }

  /// (Re)attach to the bottom-most pushed route's enter animation, or rest
  /// the root when the stack is empty.
  void _resync() {
    final target = _first;
    if (target == null) {
      _untrack();
      progress.value = 0;
      return;
    }
    if (target == _tracked) return;
    _untrack();
    _tracked = target;
    final page = target as PageRoute;
    final anim = page.animation;
    if (anim == null) {
      progress.value = 1;
      return;
    }
    progress.value = anim.value;
    _listener = () {
      if (_tracked != target) return;
      progress.value = anim.value;
    };
    anim.addListener(_listener!);
  }

  void _untrack() {
    final route = _tracked;
    final listener = _listener;
    if (route == null || listener == null) {
      _tracked = null;
      _listener = null;
      return;
    }
    (route as PageRoute).animation?.removeListener(listener);
    _tracked = null;
    _listener = null;
  }
}
