import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';

class LiveUpdatesRepository {
  LiveUpdatesRepository(this.api);
  final ApiClient api;

  /// Connection/reconnection also invalidates data: SSE is a signal, not a log.
  Stream<void> watch(CancelToken cancellation) async* {
    final body = await api.request(
      'GET',
      '/api/notifications/in-app/stream',
      streaming: true,
      cancelToken: cancellation,
    ) as ResponseBody;
    yield null;
    yield* inboxChanges(
      body.stream
          .map<List<int>>((bytes) => bytes)
          .timeout(const Duration(seconds: 45)),
    );
  }

  static Stream<void> inboxChanges(Stream<List<int>> bytes) async* {
    String? event;
    await for (final line
        in bytes.transform(utf8.decoder).transform(const LineSplitter())) {
      if (line.isEmpty) {
        if (event == 'notification.inbox.changed') yield null;
        event = null;
      } else if (line.startsWith('event:')) {
        event = line.substring(6).trim();
      }
      // Heartbeats, arbitrary event names and payload routes are never executed.
    }
  }
}
