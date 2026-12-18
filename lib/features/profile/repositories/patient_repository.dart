import 'dart:typed_data';

import 'package:dio/dio.dart';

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

  Future<void> updateAvatar(Uint8List? bytes) async {
    const path = '/api/patients/me/avatar';
    if (bytes == null) {
      await api.request('DELETE', path);
      return;
    }
    if (bytes.length < 12 || bytes.length > 5 * 1024 * 1024) {
      throw const ApiException('Ảnh cần có dung lượng tối đa 5 MB.');
    }
    final ext = bytes[0] == 0xff && bytes[1] == 0xd8
        ? 'jpeg'
        : bytes[0] == 137 && bytes[1] == 80
        ? 'png'
        : String.fromCharCodes(bytes.sublist(8, 12)) == 'WEBP'
        ? 'webp'
        : null;
    if (ext == null) {
      throw const ApiException('Vui lòng chọn ảnh JPEG, PNG hoặc WebP.');
    }
    await api.request(
      'POST',
      path,
      data: FormData.fromMap({
        'file': MultipartFile.fromBytes(
          bytes,
          filename: 'avatar.$ext',
          contentType: DioMediaType('image', ext),
        ),
      }),
    );
  }

  String _contacts(String id) =>
      '/api/patients/${Uri.encodeComponent(id)}/emergency-contacts';
  Future<void> saveContact(
    String patientId, {
    String? id,
    required String name,
    required String phone,
    required String relationship,
  }) async {
    final path = _contacts(patientId);
    await api.request(
      id == null ? 'POST' : 'PATCH',
      id == null ? path : '$path/${Uri.encodeComponent(id)}',
      data: {
        'fullName': name.trim(),
        'phoneNumber': phone.replaceAll(RegExp(r'\s+'), ''),
        'relationship': relationship.trim(),
      },
    );
  }

  Future<void> removeContact(String patientId, String id) async {
    await api.request(
      'DELETE',
      '${_contacts(patientId)}/${Uri.encodeComponent(id)}',
    );
  }

  Future<void> reorder(String patientId, List<String> ids) async {
    await api.request(
      'PUT',
      '${_contacts(patientId)}/order',
      data: {'contactIds': ids},
    );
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
        'phoneNumber': localPhone(phone)
            .replaceFirst(RegExp(r'^0(?=\d{9}$)'), '+84'),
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
