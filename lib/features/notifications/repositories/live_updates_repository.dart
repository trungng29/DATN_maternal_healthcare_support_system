import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../core/network/api_client.dart';

class LiveUpdatesRepository {
  LiveUpdatesRepository(this.api, {this.appointments = false});
  final bool appointments;
  final ApiClient api;

  /// Connection/reconnection also invalidates data: SSE is a signal, not a log.
  Stream<void> watch(CancelToken cancellation) async* {
    final body = await api.request(
      'GET',
      appointments
          ? '/api/appointment/me/stream'
          : '/api/notifications/in-app/stream',
      streaming: true,
      cancelToken: cancellation,
    ) as ResponseBody;
    yield null;
    final bytes = body.stream
        .map<List<int>>((bytes) => bytes)
        .timeout(const Duration(seconds: 45));
    yield* appointments ? appointmentChanges(bytes) : inboxChanges(bytes);
  }

  static Stream<void> appointmentChanges(Stream<List<int>> bytes) async* {
    final data = <String>[];
    await for (final line
        in bytes.transform(utf8.decoder).transform(const LineSplitter())) {
      if (line.startsWith('data:')) {
        data.add(line.substring(5).trimLeft());
      } else if (line.isEmpty && data.isNotEmpty) {
        final frame = data.join('\n');
        data.clear();
        try {
          final message = jsonDecode(frame);
          final type = message is Map ? message['eventType'] : null;
          if (type is String &&
              RegExp(r'^appointment\.[a-z_]+$').hasMatch(type)) {
            if (kDebugMode) debugPrint('SSE $type');
            yield null;
          }
        } on FormatException {
          // Bad frame or heartbeat. Keep listening to subsequent events.
        }
      }
    }
  }

  static Stream<void> inboxChanges(Stream<List<int>> bytes) async* {
    String? event;
    await for (final line
        in bytes.transform(utf8.decoder).transform(const LineSplitter())) {
      if (line.isEmpty) {
        if (event == 'notification.inbox.changed') {
          if (kDebugMode) debugPrint('SSE notification.inbox.changed');
          yield null;
        }
        event = null;
      } else if (line.startsWith('event:')) {
        event = line.substring(6).trim();
      }
      // Heartbeats, arbitrary event names and payload routes are never executed.
    }
  }
}
