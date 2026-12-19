String formatDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
String dateOnly(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
String formatTime(DateTime date) =>
    '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
String formatMoney(int amount) =>
    '${amount.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (match) => '.')} ₫';

/// Wall clock used for display in Vietnam, independent of device time zone.
DateTime clinicTime(DateTime instant) =>
    instant.toUtc().add(const Duration(hours: 7));

/// Calendar boundaries used by the clinic, independent of the device time zone.
DateTime clinicMidnight(DateTime instant) {
  final vn = clinicTime(instant);
  return DateTime.utc(vn.year, vn.month, vn.day, -7);
}

bool isClinicToday(DateTime date, {DateTime? now}) =>
    clinicMidnight(date) == clinicMidnight(now ?? DateTime.now());
