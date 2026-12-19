import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../core/network/json_response.dart';
import '../../../core/utils/request_id.dart';

String? chatOrigin() {
  const configured = String.fromEnvironment('CHATBOT_BASE_URL');
  final value = configured.isNotEmpty
      ? configured
      : defaultTargetPlatform == TargetPlatform.android
      ? 'http://10.0.2.2:8000'
      : 'http://localhost:8000';
  final uri = Uri.tryParse(value);
  if (uri == null ||
      !uri.hasAuthority ||
      uri.userInfo.isNotEmpty ||
      uri.hasQuery ||
      uri.hasFragment ||
      !['', '/'].contains(uri.path) ||
      !['http', 'https'].contains(uri.scheme) ||
      kReleaseMode && uri.scheme != 'https') {
    return null;
  }
  return uri.origin;
}

class ChatReply {
  const ChatReply(this.answer, this.type, this.insufficient);
  final String answer, type;
  final bool insufficient;
}

/// A separate client keeps patient credentials and records out of guest chat.
class ChatRepository {
  ChatRepository({Dio? client})
    : _dio =
          client ??
          Dio(
            BaseOptions(
              baseUrl: chatOrigin() ?? '',
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 90),
              followRedirects: false,
            ),
          );
  final Dio _dio;
  String? _conversation, _token;
  final cancel = CancelToken();
  bool _closed = false;
  Future<ChatReply> send(String message, {String? requestId}) async {
    if (_closed || _dio.options.baseUrl.isEmpty) {
      throw StateError('Chat unavailable');
    }
    final id = requestId ?? newRequestId();
    final res = await _dio.post(
      '/api/chat',
      cancelToken: cancel,
      data: {
        'message': message,
        'client_request_id': id,
        'conversation_id': ?_conversation,
      },
      options: Options(
        headers: {'X-Request-ID': id, 'X-Guest-Session-Token': ?_token},
      ),
    );
    final body = jsonObject(res.data);
    final answer = body['answer'] as String;
    if (answer.trim().isEmpty) throw const FormatException();
    final token = body['guest_session_token'] as String? ?? _token;
    if (token != null && token.isNotEmpty && !_closed) {
      _token = token;
      _conversation = body['conversation_id'] as String? ?? _conversation;
    }
    return ChatReply(
      answer,
      body['response_type'] as String? ?? 'answer',
      body['insufficient_evidence'] == true,
    );
  }

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    cancel.cancel();
    final conversation = _conversation, token = _token;
    _conversation = null;
    _token = null;
    try {
      if (conversation != null && token != null) {
        await _dio
            .delete(
              '/api/chat/sessions/${Uri.encodeComponent(conversation)}',
              options: Options(headers: {'X-Guest-Session-Token': token}),
            )
            .timeout(const Duration(seconds: 6));
      }
    } catch (_) {
      /* The guest session expires server-side when offline. */
    } finally {
      _dio.close(force: true);
    }
  }
}
