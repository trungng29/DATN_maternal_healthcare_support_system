import '../../../core/viewmodels/view_model.dart';
import '../models/appointment.dart';
import '../models/appointment_calendar.dart';
import '../repositories/appointment_repository.dart';

class AppointmentCalendarViewModel extends ViewModel {
  AppointmentCalendarViewModel(this.repository, {DateTime Function()? now})
    : now = now ?? DateTime.now {
    week = mondayOf(hospitalDay(this.now()));
  }
  final AppointmentRepository repository;
  final DateTime Function() now;
  late DateTime week;
  String? status;
  List<Appointment> items = [];
  bool loading = false;
  bool loaded = false;
  String? error;
  bool _refreshing = false;

  Future<void> showWeek(DateTime day) async {
    final target = mondayOf(day);
    if (target == week && loaded) return;
    week = target;
    await load();
  }

  Future<void> selectStatus(String? value, {bool refresh = true}) async {
    status = value;
    if (refresh) {
      await load();
    } else {
      revision++;
      loading = false;
      loaded = false;
      _refreshing = false;
      items = [];
      error = null;
    }
  }

  Future<void> load({bool background = false}) async {
    if (background && _refreshing) return;
    final captured = ++revision;
    final from = hospitalMidnightUtc(week);
    final until = from.add(const Duration(days: 7));
    final filter = status;
    _refreshing = true;
    if (!background || !loaded) {
      loading = true;
      loaded = false;
      items = [];
      error = null;
      emit();
    }
    try {
      final collected = <String, Appointment>{};
      final seen = <String>{};
      String? cursor;
      do {
        final page = await repository.list(
          status: filter,
          from: from,
          to: until.subtract(const Duration(milliseconds: 1)),
          limit: 100,
          cursor: cursor,
        );
        if (!current(captured)) return;
        for (final item in page.items) {
          // Also protect boundaries against a stale or overly broad API result.
          if (!item.startAt.isBefore(from) &&
              item.startAt.isBefore(until) &&
              (filter == null || item.status.apiValue == filter)) {
            collected[item.id] = item;
          }
        }
        cursor = page.nextCursor;
        if (cursor != null && !seen.add(cursor)) {
          throw StateError('Repeated appointment calendar cursor');
        }
      } while (cursor != null);
      items = collected.values.toList()
        ..sort((a, b) => a.startAt.compareTo(b.startAt));
      loaded = true;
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
}
