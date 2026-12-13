import 'dart:async';

import 'package:dio/dio.dart';

import '../../../core/viewmodels/view_model.dart';
import '../repositories/live_updates_repository.dart';

class LiveUpdatesViewModel extends ViewModel {
  LiveUpdatesViewModel(this.repository);
  final LiveUpdatesRepository repository;
  StreamSubscription<void>? _subscription;
  CancelToken? _cancellation;
  Timer? _retry;
  Timer? _debounce;
  bool _active = false;
  int _attempt = 0;
  String? lastError;

  void start() {
    if (_active || disposed) return;
    _active = true;
    _connect(revision);
  }

  void _connect(int captured) {
    if (!current(captured) || !_active) return;
    final cancellation = _cancellation = CancelToken();
    _subscription = repository
        .watch(cancellation)
        .listen(
          (_) {
            if (!current(captured) || !_active) return;
            _attempt = 0;
            lastError = null;
            invalidate();
          },
          onError: (Object error) {
            if (!current(captured) || !_active) return;
            lastError = errorMessage(error);
            _reconnect(captured);
          },
          onDone: () => _reconnect(captured),
        );
  }

  void _reconnect(int captured) {
    if (!current(captured) || !_active || _retry != null) return;
    _cancelConnection();
    final seconds = [2, 5, 10, 20, 30][_attempt.clamp(0, 4)];
    _attempt++;
    _retry = Timer(Duration(seconds: seconds), () {
      _retry = null;
      _connect(captured);
    });
  }

  /// Coalesce event bursts, including a push and SSE signal for the same change.
  void invalidate() {
    if (disposed || _debounce != null) return;
    final captured = revision;
    _debounce = Timer(const Duration(milliseconds: 250), () {
      _debounce = null;
      if (current(captured)) emit();
    });
  }

  void stop() {
    reset();
    _active = false;
    _attempt = 0;
    _retry?.cancel();
    _retry = null;
    _debounce?.cancel();
    _debounce = null;
    _cancelConnection();
  }

  void _cancelConnection() {
    final subscription = _subscription;
    _subscription = null;
    _cancellation?.cancel();
    _cancellation = null;
    if (subscription != null) {
      unawaited(
        subscription.cancel().catchError((Object error) {
          lastError = errorMessage(error);
        }),
      );
    }
  }

  @override
  void dispose() {
    stop();
    super.dispose();
  }
}
