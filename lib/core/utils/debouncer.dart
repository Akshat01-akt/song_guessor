import 'dart:async';

/// Delays running [action] until no new call has come in for [delay] —
/// used on search fields (artist search, genre search) to avoid firing an
/// API request per keystroke.
class Debouncer {
  Debouncer({this.delay = const Duration(milliseconds: 400)});

  final Duration delay;
  Timer? _timer;

  void run(void Function() action) {
    _timer?.cancel();
    _timer = Timer(delay, action);
  }

  void dispose() => _timer?.cancel();
}
