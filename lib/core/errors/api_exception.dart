import 'dart:convert';

import 'package:dio/dio.dart';

class ApiException implements Exception {
  const ApiException(this.message, {this.status, this.code, this.requestId});
  final String message;
  final int? status;
  final String? code;
  final String? requestId;

  factory ApiException.fromDio(DioException exception) {
    final status = exception.response?.statusCode;
    dynamic body = exception.response?.data;
    // Binary endpoints still return the usual JSON error envelope.
    if (body is List<int> || body is String) {
      try {
        body = jsonDecode(
          body is String ? body : utf8.decode(body as List<int>),
        );
      } on FormatException {
        body = null;
      }
    }
    String? code;
    String? requestId;
    String? serverMessage;
    if (body is Map) {
      final error = body['error'];
      if (error is Map) {
        code = error['code'] as String?;
        requestId = error['requestId'] as String?;
        serverMessage = error['message'] as String?;
      } else {
        final message = body['message'];
        serverMessage = message is String ? message : null;
        if (serverMessage == 'ACTIVE_JOURNEY_NOT_FOUND') {
          code = serverMessage;
        }
      }
    }
    final message = switch (code) {
      'CONCURRENT_UPDATE' || 'VERSION_REQUIRED' || 'VERSION_CONFLICT' =>
        'Thông tin đã thay đổi. Vui lòng tải lại trước khi lưu.',
      'INVALID_DATE_OF_BIRTH' => 'Ngày sinh không hợp lệ.',
      'PATIENT_PROFILE_NOT_FOUND' => 'Bạn chưa có hồ sơ bệnh nhân.',
      'ACTIVE_JOURNEY_NOT_FOUND' => 'Chưa có lượt khám đang hoạt động.',
      _ => switch (status) {
        400 => 'Thông tin chưa hợp lệ. Vui lòng kiểm tra lại các trường.',
        401 => 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.',
        403 => 'Tài khoản không có quyền thực hiện thao tác này.',
        404 => 'Không tìm thấy dữ liệu yêu cầu.',
        409 when serverMessage == 'Account already exists' =>
          'Email này đã được đăng ký.',
        409 => 'Dữ liệu đã thay đổi. Vui lòng tải lại và thử lại.',
        422 => 'Chưa đáp ứng điều kiện thực hiện thao tác này.',
        429 => 'Bạn thao tác quá nhanh. Vui lòng đợi rồi thử lại.',
        _ when status != null && status >= 500 =>
          'Máy chủ tạm gián đoạn. Vui lòng thử lại sau.',
        _
            when exception.type == DioExceptionType.connectionTimeout ||
                exception.type == DioExceptionType.receiveTimeout ||
                exception.type == DioExceptionType.sendTimeout =>
          'Kết nối quá lâu. Vui lòng thử lại.',
        _ => 'Không thể kết nối máy chủ. Vui lòng kiểm tra mạng và thử lại.',
      },
    };
    return ApiException(
      message,
      status: status,
      code: code,
      requestId: requestId,
    );
  }

  @override
  String toString() => message;
}
