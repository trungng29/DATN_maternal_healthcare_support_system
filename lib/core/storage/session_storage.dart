import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract interface class SessionStorage {
  Future<String?> read();
  Future<void> write(String value);
  Future<void> delete();
}

class SecureSessionStorage implements SessionStorage {
  SecureSessionStorage(String baseUrl)
    : _key =
          'antam.patient.session.v1.${base64Url.encode(utf8.encode(baseUrl))}';
  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  final String _key;
  @override
  Future<String?> read() => _storage.read(key: _key);
  @override
  Future<void> write(String value) => _storage.write(key: _key, value: value);
  @override
  Future<void> delete() => _storage.delete(key: _key);
}
