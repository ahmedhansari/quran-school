import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Calls [onIdle] once nobody touched the screen or keyboard for [after]. The
/// wall clock is used, so a computer that slept is counted as idle.
class IdleSignOut extends StatefulWidget {
  const IdleSignOut({
    super.key,
    required this.enabled,
    required this.onIdle,
    required this.child,
    this.after = const Duration(minutes: 15),
    this.clock = DateTime.now,
  });

  final bool enabled;
  final VoidCallback onIdle;
  final Widget child;
  final Duration after;
  final DateTime Function() clock;

  @override
  State<IdleSignOut> createState() => _IdleSignOutState();
}

class _IdleSignOutState extends State<IdleSignOut> {
  Timer? _timer;
  late DateTime _last = widget.clock();

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
    _watch();
  }

  @override
  void didUpdateWidget(IdleSignOut old) {
    super.didUpdateWidget(old);
    if (old.enabled != widget.enabled) _watch();
  }

  void _watch() {
    _timer?.cancel();
    _timer = null;
    if (!widget.enabled) return;
    _last = widget.clock();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => _check());
  }

  void _check() {
    if (widget.clock().difference(_last) < widget.after) return;
    _timer?.cancel();
    widget.onIdle();
  }

  void _touch() {
    // Coming back after a sleep must not count as activity first.
    if (_timer != null && _timer!.isActive) {
      _check();
      _last = widget.clock();
    }
  }

  bool _onKey(KeyEvent event) {
    _touch();
    return false;
  }

  @override
  void dispose() {
    _timer?.cancel();
    HardwareKeyboard.instance.removeHandler(_onKey);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) => _touch(),
        onPointerHover: (_) => _touch(),
        onPointerSignal: (_) => _touch(),
        child: widget.child,
      );
}
