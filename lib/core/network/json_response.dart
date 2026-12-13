import 'package:maternal_health_care/core/errors/api_exception.dart';

Map<String, dynamic> jsonObject(dynamic value) {
  if (value is Map<String, dynamic>) return value;
  throw const ApiException(
    'Dữ liệu từ máy chủ không hợp lệ.',
    code: 'INVALID_RESPONSE',
  );
}

T parseResponse<T>(T Function() parse) {
  try {
    return parse();
  } on FormatException {
    throw const ApiException(
      'Dữ liệu từ máy chủ không hợp lệ.',
      code: 'INVALID_RESPONSE',
    );
  } on TypeError {
    throw const ApiException(
      'Dữ liệu từ máy chủ không hợp lệ.',
      code: 'INVALID_RESPONSE',
    );
  }
}
