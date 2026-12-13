import '../../../core/viewmodels/view_model.dart';
import '../models/appointment.dart';
import '../repositories/appointment_repository.dart';

class AppointmentsViewModel extends ViewModel {
  AppointmentsViewModel(this.repository);
  final AppointmentRepository repository;
  List<Appointment> items = [];
  String? status;
  String? cursor;
  bool loading = false;
  bool loadingMore = false;
  String? error;
  Appointment? upcoming;
  bool upcomingLoading = false;
  String? upcomingError;
  int _request = 0;
  int _upcomingRequest = 0;
  int _pages = 1;
  bool _refreshing = false;
  bool _upcomingRefreshing = false;

  Future<void> selectStatus(String? value) async {
    status = value;
    await load();
  }

  Future<void> load({bool more = false, bool background = false}) async {
    if (background && (loading || loadingMore || _refreshing)) return;
    if (more && (loading || loadingMore || cursor == null)) return;
    final captured = revision;
    final request = ++_request;
    final previous = more ? cursor : null;
    _refreshing = background;
    if (more) {
      loadingMore = true;
    } else if (!background) {
      loading = true;
      loadingMore = false;
      items = [];
      cursor = null;
      _pages = 1;
    }
    if (!background) {
      error = null;
      emit();
    }
    try {
      final collected = <Appointment>[];
      final seen = <String>{};
      var next = previous;
      var pages = 0;
      do {
        final result = await repository.list(status: status, cursor: next);
        if (!current(captured) || request != _request) return;
        collected.addAll(result.items);
        next = result.nextCursor;
        pages++;
        if (next != null && !seen.add(next)) {
          throw StateError('Repeated appointment cursor');
        }
      } while (background && pages < _pages && next != null);
      items = {
        for (final item in [...(more ? items : <Appointment>[]), ...collected])
          item.id: item,
      }.values.toList();
      cursor = next;
      _pages = more ? _pages + pages : pages;
      error = null;
    } catch (exception) {
      if (current(captured) && request == _request) {
        error = errorMessage(exception);
      }
    } finally {
      if (current(captured) && request == _request) {
        loading = false;
        loadingMore = false;
        _refreshing = false;
        emit();
      }
    }
  }

  Future<void> loadUpcoming({bool background = false}) async {
    if (background && (upcomingLoading || _upcomingRefreshing)) return;
    final captured = revision;
    final request = ++_upcomingRequest;
    _upcomingRefreshing = true;
    upcomingLoading = !background;
    if (!background) {
      upcomingError = null;
      emit();
    }
    try {
      final result = await repository.upcoming();
      if (current(captured) && request == _upcomingRequest) {
        upcoming = result;
        upcomingError = null;
      }
    } catch (exception) {
      if (current(captured) && request == _upcomingRequest) {
        upcomingError = errorMessage(exception);
      }
    } finally {
      if (current(captured) && request == _upcomingRequest) {
        upcomingLoading = false;
        _upcomingRefreshing = false;
        emit();
      }
    }
  }

  @override
  void reset() {
    super.reset();
    items = [];
    status = null;
    cursor = null;
    loading = false;
    loadingMore = false;
    error = null;
    upcoming = null;
    upcomingLoading = false;
    upcomingError = null;
    _pages = 1;
    _refreshing = false;
    _upcomingRefreshing = false;
    repository.clearCache();
    emit();
  }
}

class AppointmentDetailViewModel extends ViewModel {
  AppointmentDetailViewModel(this.repository, this.id);
  final AppointmentRepository repository;
  final String id;
  Appointment? item;
  bool loading = true;
  String? error;
  bool _refreshing = false;
  Future<void> load({bool background = false}) async {
    if (background && _refreshing) return;
    final captured = ++revision;
    _refreshing = true;
    if (!background) {
      loading = true;
      error = null;
      emit();
    }
    try {
      final result = await repository.detail(id);
      if (current(captured)) {
        item = result;
        error = null;
      }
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
}
