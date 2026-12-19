import '../../billing/models/invoice.dart';
import '../../billing/repositories/billing_repository.dart';
import '../../health/repositories/health_repository.dart';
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
  Appointment? latestVisit;
  DateTime? _historyUpdated;
  void invalidateHistory() => _historyUpdated = null;
  bool upcomingLoading = false;
  String? upcomingError;
  String? historyError;
  bool get historyLoaded => _historyUpdated != null;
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
      emit();
    }
    try {
      final refreshHistory =
          !background ||
          _historyUpdated == null ||
          DateTime.now().difference(_historyUpdated!) >=
              const Duration(minutes: 2);
      bool valid() => current(captured) && request == _upcomingRequest;
      // Keep a confirmed appointment visible even if history is unavailable.
      Future<void> loadNext() async {
        try {
          final result = await repository.upcoming();
          if (!valid()) return;
          upcoming = result;
          upcomingError = null;
        } catch (exception) {
          if (valid()) upcomingError = errorMessage(exception);
        }
      }

      Future<void> loadHistory() async {
        try {
          final visit = await repository.latestCompleted();
          if (!valid()) return;
          latestVisit = visit;
          _historyUpdated = DateTime.now();
          historyError = null;
        } catch (exception) {
          if (valid()) historyError = errorMessage(exception);
        }
      }

      await Future.wait<void>([loadNext(), if (refreshHistory) loadHistory()]);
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
    latestVisit = null;
    invalidateHistory();
    upcomingLoading = false;
    upcomingError = null;
    historyError = null;
    _pages = 1;
    _refreshing = false;
    _upcomingRefreshing = false;
    repository.clearCache();
    emit();
  }
}

class AppointmentDetailViewModel extends ViewModel {
  AppointmentDetailViewModel({
    required this.repository,
    required this.health,
    required this.billing,
    required this.id,
    required this.patientId,
  });
  final AppointmentRepository repository;
  final HealthRepository health;
  final BillingRepository billing;
  final String id, patientId;
  Appointment? item;
  VisitData? results;
  List<Invoice> invoices = const [];
  bool loading = true, resultsLoading = false, invoicesLoading = false;
  String? error, resultsError, invoicesError;
  DateTime? _lastResults;
  bool _refreshing = false, _again = false;

  Future<void> load({bool background = false}) async {
    if (_refreshing) {
      if (!background) _again = true;
      return;
    }
    final captured = revision;
    _refreshing = true;
    loading = item == null;
    if (!background) emit();
    try {
      final appointment = await repository.detail(id);
      if (!current(captured)) return;
      if (appointment.id != id ||
          appointment.patientId != null && appointment.patientId != patientId) {
        item = null;
        results = null;
        invoices = const [];
        throw const FormatException('Appointment mismatch');
      }
      final changed =
          item?.encounterId != appointment.encounterId ||
          item?.status != appointment.status ||
          item?.version != appointment.version;
      if (item?.encounterId != appointment.encounterId) {
        invoices = const [];
        invoicesError = null;
      }
      if (item?.encounterId != appointment.encounterId ||
          appointment.status != AppointmentStatus.completed) {
        results = null;
        resultsError = null;
        _lastResults = null;
      }
      item = appointment;
      error = null;
      loading = false;
      final refreshClinical =
          appointment.status == AppointmentStatus.completed &&
          (!background ||
              changed ||
              _lastResults == null ||
              DateTime.now().difference(_lastResults!) >=
                  const Duration(minutes: 2));
      resultsLoading = refreshClinical && results == null;
      invoicesLoading = invoices.isEmpty && (!background || changed);
      emit();
      await Future.wait([
        _invoices(appointment, captured),
        if (refreshClinical) _results(appointment, captured),
      ]);
    } catch (e) {
      if (current(captured)) error = errorMessage(e);
    } finally {
      if (current(captured)) {
        _refreshing = false;
        loading = false;
        emit();
        if (_again) {
          _again = false;
          await load();
        }
      }
    }
  }

  Future<void> _results(Appointment visit, int captured) async {
    try {
      final value = await health.visit(visit, patientId);
      if (!current(captured)) return;
      results = value;
      resultsError = null;
      _lastResults = DateTime.now();
    } catch (e) {
      if (current(captured)) {
        resultsError = healthError(e);
        results = null;
      }
    } finally {
      if (current(captured)) {
        resultsLoading = false;
        emit();
      }
    }
  }

  Future<void> _invoices(Appointment visit, int captured) async {
    try {
      final value = await billing.forVisit(
        appointmentId: id,
        patientId: patientId,
        encounterId: visit.encounterId,
      );
      if (!current(captured)) return;
      invoices = value;
      invoicesError = null;
    } catch (e) {
      if (current(captured)) invoicesError = errorMessage(e);
    } finally {
      if (current(captured)) {
        invoicesLoading = false;
        emit();
      }
    }
  }
}
