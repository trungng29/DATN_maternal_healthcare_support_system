import 'dart:typed_data';

import 'package:maternal_health_care/models.dart';
import 'package:maternal_health_care/api/api_client.dart';

class PatientRepository {
  PatientRepository(this.api);
  final ApiClient api;

  /// Same private binary endpoint used by the website, owned by the JWT account.
  Future<Uint8List?> avatar() async {
    try {
      final body = await api.request(
        'GET',
        '/api/patients/me/avatar',
        binary: true,
        headers: {'Accept': 'image/webp,image/*'},
      );
      if (body is! List<int> || body.isEmpty) {
        throw const ApiException(
          'Chưa tải được ảnh đại diện.',
          code: 'INVALID_AVATAR',
        );
      }
      return body is Uint8List ? body : Uint8List.fromList(body);
    } on ApiException catch (error) {
      // The patient service's global filter returns NOT_FOUND for no avatar.
      // This matches the website's loadPrivateAvatar fallback.
      if (error.status == 404) return null;
      rethrow;
    }
  }

  Future<Patient> me() async {
    final body = await api.request('GET', '/api/patients/me');
    return parseResponse(
      () => Patient.fromJson(jsonObject(jsonObject(body)['data'])),
    );
  }

  Future<Patient> save({
    required String name,
    required String phone,
    required DateTime birthday,
    required String address,
    required String? nationalId,
    int? version,
  }) async {
    final body = await api.request(
      'PUT',
      '/api/patients/me',
      data: {
        'fullName': name.trim(),
        'phoneNumber': phone.replaceAll(RegExp(r'\s+'), ''),
        'dateOfBirth': dateOnly(birthday),
        'address': address.trim().isEmpty ? null : address.trim(),
        'nationalId': nationalId,
        'version': ?version,
      },
    );
    return parseResponse(
      () => Patient.fromJson(jsonObject(jsonObject(body)['data'])),
    );
  }
}
