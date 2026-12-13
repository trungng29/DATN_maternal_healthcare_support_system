import 'package:maternal_health_care/core/network/json_response.dart';

class AuthUser {
  const AuthUser({required this.id, required this.email, required this.role});
  final String id;
  final String email;
  final String role;
  factory AuthUser.fromJson(Map<String, dynamic> json) => AuthUser(
    id: json['userId'] as String,
    email: json['email'] as String,
    role: json['role'] as String,
  );
  Map<String, dynamic> toJson() => {'userId': id, 'email': email, 'role': role};
}

class Session {
  const Session({
    required this.accessToken,
    required this.refreshToken,
    required this.user,
  });
  final String accessToken;
  final String refreshToken;
  final AuthUser user;
  factory Session.fromJson(Map<String, dynamic> json) {
    final session = Session(
      accessToken: json['accessToken'] as String,
      refreshToken: json['refreshToken'] as String,
      user: AuthUser.fromJson(jsonObject(json['user'])),
    );
    if (session.accessToken.isEmpty || session.refreshToken.isEmpty) {
      throw const FormatException('Empty session tokens');
    }
    return session;
  }
  Map<String, dynamic> toJson() => {
    'accessToken': accessToken,
    'refreshToken': refreshToken,
    'user': user.toJson(),
  };
}
