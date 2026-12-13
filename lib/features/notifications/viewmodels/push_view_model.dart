import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/viewmodels/view_model.dart';
import '../services/push_gateway.dart';
import '../models/notification_destination.dart';
import '../repositories/notification_repository.dart';

/// Serializes binding operations so late token refreshes cannot rebind after logout.
class PushViewModel extends ViewModel {
  PushViewModel(
    this.repository, {
    PushGateway? gateway,
    InstallationStorage? storage,
    bool? enabled,
  }) : gateway = gateway ?? FirebasePushGateway(),
       storage = storage ?? SecureInstallationStorage(),
       enabled =
           enabled ??
           (pushEnabled &&
               !kIsWeb &&
               [
                 TargetPlatform.android,
                 TargetPlatform.iOS,
               ].contains(defaultTargetPlatform));
  final NotificationRepository repository;
  final PushGateway gateway;
  final InstallationStorage storage;
  final bool enabled;
  PushAvailability availability = PushAvailability.disabled;
  String? error;
  String? _account;
  String? _installation;
  String? _token;
  String? _binding;
  bool _initialized = false;
  final _subscriptions = <StreamSubscription<dynamic>>[];
  final _seen = <String>{};
  final _tapped = <String>{};
  final _destinations = StreamController<NotificationDestination>.broadcast();
  Stream<NotificationDestination> get destinations => _destinations.stream;
  NotificationDestination? pendingDestination;
  VoidCallback? onInboxChanged;
  Future<void> _operations = Future.value();
  Future<void> _serialize(Future<void> Function() action) {
    final task = _operations.then((_) => action());
    _operations = task.then<void>(
      (_) {},
      onError: (Object exception) {
        error = errorMessage(exception);
        availability = PushAvailability.unavailable;
        emit();
      },
    );
    return _operations;
  }

  Future<void> activate(String accountId) {
    final captured = revision;
    return _serialize(() async {
      if (!enabled || !current(captured)) return;
      if (_account != accountId) {
        _binding = null;
        _token = null;
        pendingDestination = null;
      }
      _account = accountId;
      try {
        if (!_initialized) {
          availability = PushAvailability.initializing;
          emit();
          final granted = await gateway.initialize();
          _initialized = true;
          if (disposed) return;
          _subscriptions.add(
            gateway.foreground.listen((data) => unawaited(_receive(data))),
          );
          _subscriptions.add(gateway.opened.listen(_open));
          _subscriptions.add(
            gateway.tokenChanges.listen((token) {
              unawaited(
                _serialize(() async {
                  if (_account != null &&
                      availability != PushAvailability.denied) {
                    await _register(token);
                  }
                }),
              );
            }),
          );
          if (!current(captured)) return;
          if (!granted) {
            availability = PushAvailability.denied;
            emit();
            return;
          }
        } else {
          final granted = await gateway.permission();
          if (!current(captured)) return;
          if (!granted) {
            availability = PushAvailability.denied;
            emit();
            return;
          }
        }
        final token = await gateway.token();
        if (!current(captured)) return;
        if (token == null) {
          error = 'Đang chờ token thông báo từ thiết bị.';
          availability = PushAvailability.unavailable;
          emit();
          return;
        }
        await _register(token);
        if (!current(captured)) return;
        final initial = await gateway.initialMessage();
        if (current(captured) && initial != null) _open(initial);
      } catch (exception) {
        if (!current(captured)) return;
        error = errorMessage(exception);
        availability = PushAvailability.unavailable;
        emit();
      }
    });
  }

  Future<void> _register(String token) async {
    final captured = revision;
    if (_account == null || disposed) return;
    if (_token == token && _binding != null) {
      availability = PushAvailability.ready;
      error = null;
      emit();
      return;
    }
    _installation ??= await storage.read();
    if (_installation == null) {
      _installation = newInstallationId();
      await storage.write(_installation!);
    }
    if (!current(captured)) return;
    final binding = await repository.registerDevice(
      installationId: _installation!,
      token: token,
      platform: gateway.platform,
    );
    if (!current(captured)) return;
    _binding = binding;
    _token = token;
    availability = PushAvailability.ready;
    error = null;
    emit();
  }

  bool _matches(NotificationDestination destination) =>
      !disposed &&
      availability == PushAvailability.ready &&
      _account != null &&
      _binding != null &&
      destination.recipientAccountId == _account &&
      destination.bindingId == _binding;
  Future<void> _receive(Map<String, dynamic> data) => _serialize(() async {
    final destination = NotificationDestination.fromData(data);
    if (!_matches(destination) ||
        destination.notificationId == null ||
        !_seen.add(destination.notificationId!)) {
      return;
    }
    if (_seen.length > 100) _seen.remove(_seen.first);
    onInboxChanged?.call();
    try {
      await gateway.show(data);
    } catch (exception) {
      error = errorMessage(exception);
      emit();
    }
  });

  void _open(Map<String, dynamic> data) {
    final destination = NotificationDestination.fromData(data);
    if (!_matches(destination)) return;
    final id = destination.notificationId;
    if (id != null && !_tapped.add(id)) return;
    if (_tapped.length > 100) _tapped.remove(_tapped.first);
    pendingDestination = destination;
    _destinations.add(destination);
  }

  NotificationDestination? takePending() {
    final value = pendingDestination;
    pendingDestination = null;
    return value;
  }

  Future<void> deactivate() {
    reset();
    _account = null;
    pendingDestination = null;
    _seen.clear();
    _tapped.clear();
    _binding = null;
    return _serialize(() async {
      final installation = _installation;
      _binding = null;
      _token = null;
      if (!enabled || !_initialized) return;
      try {
        if (installation != null) await repository.removeDevice(installation);
      } catch (exception) {
        error =
            'Chưa hủy liên kết thông báo trên server: ${errorMessage(exception)}';
      }
      try {
        await gateway.clear();
      } catch (exception) {
        error =
            'Chưa xóa token thông báo trên thiết bị: ${errorMessage(exception)}';
      }
      emit();
    });
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    // Initialization may still own native resources. Close them after it settles.
    unawaited(_operations.then((_) => gateway.dispose()));
    unawaited(_destinations.close());
    super.dispose();
  }
}
