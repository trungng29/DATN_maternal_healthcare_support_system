import '../../../core/errors/api_exception.dart';
import '../../../core/viewmodels/view_model.dart';
import '../models/patient.dart';

typedef SaveProfile = Future<void> Function({
  required String name,
  required String phone,
  required DateTime birthday,
  required String address,
  required String? nationalId,
  required int? expectedVersion,
});

class ProfileEditorViewModel extends ViewModel {
  ProfileEditorViewModel({
    required this.saveProfile,
    required this.reloadProfile,
  });
  final SaveProfile saveProfile;
  final Future<Patient> Function() reloadProfile;
  bool saving = false;
  bool conflict = false;
  String? error;
  Future<bool> save({
    required String name,
    required String phone,
    required DateTime birthday,
    required String address,
    required String? nationalId,
    required int? expectedVersion,
  }) async {
    if (saving || conflict) return false;
    final captured = revision;
    saving = true;
    error = null;
    conflict = false;
    emit();
    try {
      await saveProfile(
        name: name,
        phone: phone,
        birthday: birthday,
        address: address,
        nationalId: nationalId,
        expectedVersion: expectedVersion,
      );
      return current(captured);
    } catch (exception) {
      if (current(captured)) {
        error = errorMessage(exception);
        conflict = exception is ApiException && exception.status == 409;
      }
      return false;
    } finally {
      if (current(captured)) {
        saving = false;
        emit();
      }
    }
  }

  Future<Patient?> reload() async {
    if (saving) return null;
    final captured = revision;
    saving = true;
    error = null;
    emit();
    try {
      final patient = await reloadProfile();
      if (!current(captured)) return null;
      conflict = false;
      return patient;
    } catch (exception) {
      if (current(captured)) error = errorMessage(exception);
      return null;
    } finally {
      if (current(captured)) {
        saving = false;
        emit();
      }
    }
  }
}
