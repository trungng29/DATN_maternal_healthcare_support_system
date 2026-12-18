import 'package:maternal_health_care/api/api_client.dart';

class AuthRepository {
  AuthRepository(this.api);
  final ApiClient api;
  Future<void> login(String email, String password) async {
    final revision = api.sessionRevision;
    dynamic body;
    try {
      body = await api.request(
        'POST',
        '/auth/login',
        authenticated: false,
        data: {'email': email.trim(), 'password': password},
      );
    } on ApiException catch (error) {
      if (error.status == 401) {
        throw const ApiException(
          'Email hoặc mật khẩu không đúng.',
          status: 401,
        );
      }
      rethrow;
    }
    final session = parseResponse(() => Session.fromJson(jsonObject(body)));
    if (session.user.role != 'PATIENT') {
      try {
        await api.request(
          'POST',
          '/auth/logout',
          authenticated: false,
          data: {'refreshToken': session.refreshToken},
        );
      } on ApiException {
        api.recordCleanupIssue('REJECTED_ROLE_SESSION_REVOCATION_FAILED');
      }
    }
    await api.acceptSession(session, expectedRevision: revision);
  }

  Future<AuthUser> me() async {
    final body = await api.request('GET', '/auth/me');
    final user = parseResponse(
      () => AuthUser.fromJson(jsonObject(jsonObject(body)['user'])),
    );
    if (user.role != 'PATIENT' || user.id != api.session?.user.id) {
      await api.clearSession(expired: true);
      throw const ApiException(
        'Ứng dụng này dành cho tài khoản bệnh nhân.',
        status: 403,
      );
    }
    return user;
  }

  Future<void> register(String email, String password) async {
    await api.request(
      'POST',
      '/auth/register',
      authenticated: false,
      data: {'email': email.trim(), 'password': password},
    );
  }

  Future<void> changePassword(
    String currentPassword,
    String newPassword,
  ) async {
    await api.request(
      'POST',
      '/auth/change-password',
      retryUnauthorized: false,
      data: {'currentPassword': currentPassword, 'newPassword': newPassword},
    );
  }

  Future<void> resetPassword(String token, String newPassword) async {
    await api.request(
      'POST',
      '/auth/reset-password',
      authenticated: false,
      data: {'token': token, 'newPassword': newPassword},
    );
  }

  Future<void> forgotPassword(String email) async {
    await api.request(
      'POST',
      '/auth/forgot-password',
      authenticated: false,
      data: {'email': email.trim()},
    );
  }
}
