import 'package:flutter/foundation.dart';

import '../../../core/viewmodels/view_model.dart';
import '../models/patient.dart';
import '../repositories/patient_repository.dart';

class ProfileViewModel extends ViewModel {
  ProfileViewModel(this.repository);
  final PatientRepository repository;
  Patient? patient;
  Uint8List? avatarBytes;
  String? avatarError;
  bool avatarLoading = false;
  String? refreshError;
  bool _refreshing = false;
  bool _saving = false;
  int _request = 0;

  Future<void> loadAvatar() async {
    if (avatarLoading || disposed) return;
    final captured = revision;
    avatarLoading = true;
    emit();
    try {
      final bytes = await repository.avatar();
      if (current(captured)) {
        // Keep the same memory image while unchanged: no flicker/redecode on polls.
        if (!listEquals(avatarBytes, bytes)) avatarBytes = bytes;
        avatarError = null;
      }
    } catch (exception) {
      if (current(captured)) avatarError = errorMessage(exception);
    } finally {
      if (current(captured)) {
        avatarLoading = false;
        emit();
      }
    }
  }

  Future<void> refresh() async {
    if (_refreshing || _saving || disposed) return;
    final captured = revision;
    _refreshing = true;
    try {
      await Future.wait([reload(), loadAvatar()]);
      if (current(captured)) refreshError = null;
    } catch (exception) {
      if (current(captured)) refreshError = errorMessage(exception);
    } finally {
      if (current(captured)) _refreshing = false;
    }
  }

  Future<Patient> reload() async {
    final captured = revision;
    final request = ++_request;
    final result = await repository.me();
    if (current(captured) && request == _request) {
      patient = result;
      emit();
    }
    return result;
  }

  Future<void> save({
    required String name,
    required String phone,
    required DateTime birthday,
    required String address,
    required String? nationalId,
    required int? expectedVersion,
  }) async {
    final captured = revision;
    final request = ++_request;
    _saving = true;
    try {
      final result = await repository.save(
        name: name,
        phone: phone,
        birthday: birthday,
        address: address,
        nationalId: nationalId,
        version: expectedVersion,
      );
      if (current(captured) && request == _request) {
        patient = result;
        emit();
      }
    } finally {
      if (current(captured)) _saving = false;
    }
  }

  @override
  void reset() {
    super.reset();
    patient = null;
    avatarBytes = null;
    avatarError = null;
    avatarLoading = false;
    _refreshing = false;
    _saving = false;
    refreshError = null;
    emit();
  }

  @override
  void dispose() {
    avatarBytes = null;
    avatarError = null;
    avatarLoading = false;
    super.dispose();
  }
}
