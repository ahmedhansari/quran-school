import 'dart:async';

/// Runs a sync on start, every [interval], and when the connection comes back.
class SyncScheduler {
  SyncScheduler({required this.run, required this.online, this.interval = const Duration(minutes: 15)});

  final Future<void> Function() run;
  final Stream<bool> online;
  final Duration interval;

  Timer? _timer;
  StreamSubscription<bool>? _subscription;
  bool _wasOnline = true;

  void start() {
    _timer = Timer.periodic(interval, (_) => _safeRun());
    _subscription = online.listen((isOnline) {
      final returned = isOnline && !_wasOnline;
      _wasOnline = isOnline;
      if (returned) _safeRun();
    }, onError: (Object _) {});
    _safeRun();
  }

  void dispose() {
    _timer?.cancel();
    _subscription?.cancel();
  }

  Future<void> _safeRun() async {
    try {
      await run();
    } catch (_) {
      // The next trigger tries again; the outbox keeps everything until then.
    }
  }
}
