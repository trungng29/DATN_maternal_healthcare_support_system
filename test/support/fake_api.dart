import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:maternal_health_care/api/api_client.dart';

class MemorySessionStorage implements SessionStorage {
  String? value;
  @override
  Future<String?> read() async => value;
  @override
  Future<void> write(String value) async {
    this.value = value;
  }

  @override
  Future<void> delete() async {
    value = null;
  }
}

ResponseBody reply(dynamic body, [int status = 200]) => ResponseBody.fromString(
  body == null ? '' : jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

class FakeAdapter implements HttpClientAdapter {
  FakeAdapter(this.handler);
  final FutureOr<ResponseBody> Function(RequestOptions) handler;
  final List<RequestOptions> requests = [];
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

Map<String, dynamic> authUser({String role = 'PATIENT'}) => {
  'userId': '11111111-1111-4111-8111-111111111111',
  'email': 'patient@example.com',
  'role': role,
};
Map<String, dynamic> sessionBody({
  String access = 'access-old',
  String refresh = 'refresh-old',
  String role = 'PATIENT',
}) => {
  'accessToken': access,
  'refreshToken': refresh,
  'expiresIn': 900,
  'tokenType': 'Bearer',
  'user': authUser(role: role),
};
Map<String, dynamic> patientBody({
  String name = 'Nguyễn Thị An',
  int version = 1,
}) => {
  'id': '22222222-2222-4222-8222-222222222222',
  'fullName': name,
  'dateOfBirth': '1997-06-15',
  'phoneNumber': '+84901234567',
  'address': 'TP. Hồ Chí Minh',
  'nationalId': '012345678901',
  'nationalIdMasked': '********8901',
  'profileStatus': 'COMPLETE',
  'version': version,
  'emergencyContacts': [],
};
Map<String, dynamic> appointmentBody({
  String id = 'appointment-1',
  String status = 'BOOKED',
}) => {
  'id': id,
  'appointmentCode': 'APTM-EXAMPLE',
  'status': status,
  'version': 1,
  'startAt': '2026-11-08T01:00:00.000Z',
  'endAt': '2026-11-08T01:30:00.000Z',
  'assignedDoctorId': null,
  'roomName': 'Phòng khám sản',
  'pricing': {
    'serviceName': 'Khám thai',
    'estimatedTotalMinor': 250000,
    'currency': 'VND',
  },
};

Map<String, dynamic> invoiceBody({
  String id = '66666666-6666-4666-8666-666666666666',
  String status = 'OPEN',
  int balance = 250000,
}) => {
  'id': id,
  'invoiceNumber': 'INV-TEST',
  'patientId': '22222222-2222-4222-8222-222222222222',
  'appointmentId': null,
  'status': status,
  'currency': 'VND',
  'totalMinor': 250000,
  'paidMinor': 250000 - balance,
  'balanceMinor': balance,
  'version': 1,
  'createdAt': '2026-11-29T01:00:00.000Z',
  'dueAt': null,
  'paidAt': null,
  'payment': null,
  'lines': [
    {
      'descriptionSnapshot': 'Khám thai',
      'quantity': 1,
      'unitAmountMinor': 250000,
      'lineAmountMinor': 250000,
    },
  ],
};
Map<String, dynamic> noticeBody({
  bool read = false,
  String resourceType = 'appointment',
}) => {
  'id': '77777777-7777-4777-8777-777777777777',
  'category': 'BOOKING',
  'title': 'Nhắc lịch khám',
  'body': 'Thông tin lịch khám đã cập nhật.',
  'createdAt': '2026-11-29T01:00:00.000Z',
  'readAt': read ? '2026-11-29T02:00:00.000Z' : null,
  'resourceType': resourceType,
  'resourceId': '88888888-8888-4888-8888-888888888888',
};

class FakeApi {
  FakeApi({bool persisted = false}) {
    if (persisted) storage.value = jsonEncode(sessionBody());
    adapter = FakeAdapter((options) async {
      final override = overrides[options.path];
      if (override != null) return override(options);
      return switch (options.path) {
        '/auth/login' || '/auth/refresh' => reply(sessionBody()),
        '/auth/me' => reply({'user': authUser()}),
        '/auth/register' => reply({'user': authUser()}, 201),
        '/auth/logout' => reply(null, 204),
        '/auth/forgot-password' => reply({
          'message': 'Instructions will be sent.',
        }, 202),
        '/api/patients/me' => reply({'data': patientBody()}),
        '/api/patients/me/avatar' => reply({
          'error': {'code': 'NOT_FOUND', 'message': 'Resource was not found'},
        }, 404),
        '/api/billing/invoices' => reply({
          'items': [invoiceBody()],
          'nextPageToken': null,
        }),
        '/api/billing/invoices/66666666-6666-4666-8666-666666666666' => reply(
          invoiceBody(),
        ),
        '/api/notifications/in-app' => reply({
          'items': [],
          'page': 1,
          'pageSize': 20,
          'total': 0,
        }),
        '/api/notifications/in-app/unread-count' => reply({'count': 0}),
        '/api/appointment/appointments' => reply({
          'items': [],
          'nextPageToken': null,
        }),
        '/api/queue/me/journeys/active' => reply({
          'message': 'ACTIVE_JOURNEY_NOT_FOUND',
        }, 404),
        _ => reply({'message': 'No route'}, 404),
      };
    });
    api = ApiClient(
      baseUrl: 'http://test.local',
      storage: storage,
      dio: Dio()..httpClientAdapter = adapter,
    );
  }
  final storage = MemorySessionStorage();
  final overrides = <String, FutureOr<ResponseBody> Function(RequestOptions)>{};
  late final FakeAdapter adapter;
  late final ApiClient api;
}
