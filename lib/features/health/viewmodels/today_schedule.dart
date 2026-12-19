import '../../../core/viewmodels/view_model.dart';
import '../../../core/utils/formatters.dart';
import '../repositories/health_repository.dart';
import '../services/medication_alarms.dart';

class TodaySchedule extends ViewModel {
  TodaySchedule(this.repository, {MedicationAlarms? alarms})
    : alarms = alarms ?? MedicationAlarms();
  final HealthRepository repository;
  final MedicationAlarms alarms;
  List<({String time, String name})> doses = const [];
  String? day;
  bool loadFailed = false;
  Map<String, List<String>> groupsAt(DateTime now) {
    if (day != dateOnly(clinicTime(now))) return const {};
    final groups = <String, List<String>>{};
    for (final dose in doses) {
      (groups[dose.time] ??= []).add(dose.name);
    }
    return groups;
  }

  String? nextAt(DateTime now) {
    final current = formatTime(clinicTime(now));
    return groupsAt(now).keys
        .where((time) => time.compareTo(current) >= 0)
        .firstOrNull;
  }

  ReminderAccess access = ReminderAccess.off;
  DateTime? _updated;
  int _request = 0;
  bool _loading = false;
  void invalidate() => _updated = null;

  Future<void> reload(
    String patientId, {
    bool background = false,
    DateTime? now,
    bool? enable,
  }) async {
    final instant = now ?? DateTime.now();
    final today = dateOnly(clinicTime(instant));
    if (disposed || (enable == null && _loading)) return;
    if (background &&
        _updated != null &&
        clinicMidnight(_updated!) == clinicMidnight(instant) &&
        instant.difference(_updated!) < const Duration(minutes: 2)) {
      return;
    }
    _loading = true;
    final captured = revision, request = ++_request;
    bool valid() => current(captured) && request == _request;
    try {
      final slots = await repository.medicationPlan(patientId, today);
      if (!valid()) return;
      day = today;
      loadFailed = false;
      doses = dosesOn(slots, today);
      final status = await alarms.sync(patientId, slots, enable: enable);
      if (valid()) {
        access = status;
        _updated = instant;
      }
    } catch (_) {
      if (valid()) {
        loadFailed = true;
        if (day != today || enable != null) doses = const [];
        access = ReminderAccess.failed;
        _updated = null;
        // A saved deletion/edit must not leave a stale device alarm on a failed refetch.
        if (enable != null) {
          await alarms.sync(patientId, const [], enable: enable);
        }
      }
    } finally {
      if (valid()) {
        _loading = false;
        emit();
      }
    }
  }

  @override
  void reset() {
    super.reset();
    invalidate();
    _loading = false;
    access = ReminderAccess.off;
    day = null;
    loadFailed = false;
    doses = const [];
  }
}
