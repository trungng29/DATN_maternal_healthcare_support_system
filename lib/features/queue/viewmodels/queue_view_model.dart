import '../../../core/viewmodels/view_model.dart';
import '../models/queue_journey.dart';
import '../repositories/queue_repository.dart';

class QueueViewModel extends ViewModel {
  QueueViewModel(this.repository);
  final QueueRepository repository;
  QueueJourney? journey;
  bool loading = false;
  bool loaded = false;
  String? error;
  DateTime? updatedAt;
  bool _refreshing = false;
  Future<void> refresh({bool background = false}) async {
    if (_refreshing) return;
    final captured = revision;
    _refreshing = true;
    loading = !background || !loaded;
    if (!background) {
      error = null;
      emit();
    }
    try {
      final result = await repository.active();
      if (!current(captured)) return;
      journey = result;
      loaded = true;
      updatedAt = DateTime.now();
      error = null;
    } catch (exception) {
      if (current(captured)) error = errorMessage(exception);
    } finally {
      if (current(captured)) {
        loading = false;
        _refreshing = false;
        emit();
      }
    }
  }

  @override
  void reset() {
    super.reset();
    journey = null;
    loading = false;
    loaded = false;
    error = null;
    updatedAt = null;
    _refreshing = false;
    emit();
  }
}
