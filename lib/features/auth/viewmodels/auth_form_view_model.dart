import '../../../core/viewmodels/view_model.dart';
import '../repositories/auth_repository.dart';

class AuthFormViewModel extends ViewModel {
  AuthFormViewModel(this.repository);
  final AuthRepository repository;
  bool submitting = false;
  bool sent = false;
  String? error;
  Future<bool> submit({
    required bool registration,
    required String email,
    required String password,
  }) async {
    if (submitting) return false;
    final captured = revision;
    submitting = true;
    error = null;
    emit();
    try {
      if (registration) {
        await repository.register(email, password);
      } else {
        await repository.forgotPassword(email);
      }
      if (!current(captured)) return false;
      sent = !registration;
      return true;
    } catch (exception) {
      if (current(captured)) error = errorMessage(exception);
      return false;
    } finally {
      if (current(captured)) {
        submitting = false;
        emit();
      }
    }
  }
}
