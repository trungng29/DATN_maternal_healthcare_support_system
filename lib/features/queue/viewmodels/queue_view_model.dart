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
  Future<void>? _pending;
  Future<void> refresh({bool background = false}) {
    final captured = revision;
    return _pending ??= _fetch(background).whenComplete(() {
      if (current(captured)) _pending = null;
    });
  }

  Future<void> _fetch(bool background) async {
    final captured = revision;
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
    _pending = null;
    emit();
  }
}
