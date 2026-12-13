import '../../../core/network/api_client.dart';
import '../../../core/errors/api_exception.dart';
import '../../../core/viewmodels/view_model.dart';
import '../../profile/models/patient.dart';
import '../../profile/viewmodels/profile_view_model.dart';
import '../models/session.dart';
import '../repositories/auth_repository.dart';

enum SessionPhase {
  restoring,
  signedOut,
  loadingProfile,
  needsProfile,
  ready,
  profileError,
}

class SessionViewModel extends ViewModel {
  SessionViewModel(this.api, this.auth, this.profile) {
    api.onSessionExpired = expire;
  }
  final ApiClient api;
  final AuthRepository auth;
  final ProfileViewModel profile;
  SessionPhase phase = SessionPhase.restoring;
  AuthUser? user;
  ({String email, String name})? registrationDraft;
  String? error;
  String? profileError;
  bool busy = false;
  Future<void>? _initializing;
  Future<void> initialize() => _initializing ??= _initialize();
  Future<void> _initialize() async {
    final captured = revision;
    try {
      await api.restoreSession();
      if (!current(captured)) return;
      if (api.session == null) {
        phase = SessionPhase.signedOut;
        emit();
        return;
      }
      user = api.session!.user;
      await retryProfile();
    } catch (exception) {
      if (!current(captured)) return;
      phase = SessionPhase.signedOut;
      error = errorMessage(exception);
      emit();
    }
  }

  Future<bool> login(String email, String password) async {
    if (busy) return false;
    final captured = revision;
    busy = true;
    error = null;
    emit();
    try {
      await auth.login(email, password);
      if (!current(captured)) return false;
      user = api.session!.user;
      if (registrationDraft?.email.toLowerCase() != user!.email.toLowerCase()) {
        registrationDraft = null;
      }
      await retryProfile();
      return user != null;
    } catch (exception) {
      if (current(captured)) error = errorMessage(exception);
      return false;
    } finally {
      if (current(captured)) {
        busy = false;
        emit();
      }
    }
  }

  Future<void> retryProfile() async {
    final captured = revision;
    phase = SessionPhase.loadingProfile;
    profileError = null;
    emit();
    try {
      final account = await auth.me();
      if (!current(captured)) return;
      user = account;
      await profile.reload();
      if (!current(captured)) return;
      phase = SessionPhase.ready;
    } catch (exception) {
      if (!current(captured)) return;
      if (exception is ApiException &&
          exception.status == 404 &&
          exception.code == 'PATIENT_PROFILE_NOT_FOUND') {
        phase = SessionPhase.needsProfile;
      } else {
        phase = SessionPhase.profileError;
        profileError = errorMessage(exception);
      }
    }
    emit();
  }

  Future<void> saveProfile({
    required String name,
    required String phone,
    required DateTime birthday,
    required String address,
    required String? nationalId,
    required int? expectedVersion,
  }) async {
    final captured = revision;
    await profile.save(
      name: name,
      phone: phone,
      birthday: birthday,
      address: address,
      nationalId: nationalId,
      expectedVersion: expectedVersion,
    );
    if (!current(captured) || user == null) return;
    phase = SessionPhase.ready;
    registrationDraft = null;
    profileError = null;
    emit();
  }

  Future<Patient> reloadPatient() => profile.reload();
  void expire() {
    if (disposed) return;
    reset();
    error = 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.';
    emit();
  }

  Future<void> logout() async {
    reset();
    busy = true;
    error = null;
    emit();
    try {
      await api.logout();
    } catch (exception) {
      error = errorMessage(exception);
    } finally {
      busy = false;
      emit();
    }
  }

  @override
  void reset() {
    super.reset();
    user = null;
    registrationDraft = null;
    busy = false;
    profileError = null;
    phase = SessionPhase.signedOut;
    profile.reset();
    emit();
  }

  @override
  void dispose() {
    api.onSessionExpired = null;
    super.dispose();
  }
}
