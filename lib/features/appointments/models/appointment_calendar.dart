import 'dart:math' as math;

import 'appointment.dart';

/// UTC values representing hospital wall-clock fields, never device local time.
DateTime hospitalTime(DateTime instant) =>
    instant.toUtc().add(const Duration(hours: 7));

DateTime hospitalDay(DateTime instant) {
  final time = hospitalTime(instant);
  return DateTime.utc(time.year, time.month, time.day);
}

DateTime mondayOf(DateTime day) =>
    DateTime.utc(day.year, day.month, day.day - (day.weekday - 1));

DateTime hospitalMidnightUtc(DateTime day) => DateTime.utc(
  day.year,
  day.month,
  day.day,
).subtract(const Duration(hours: 7));

class TimetableEntry {
  TimetableEntry(this.appointment, this.startMinute, this.endMinute);
  final Appointment appointment;
  final double startMinute;
  final double endMinute;
  int column = 0;
  int columns = 1;
}

/// Real durations determine placement; overlapping entries get separate lanes.
List<TimetableEntry> timetableEntries(List<Appointment> items, DateTime day) {
  final entries = <TimetableEntry>[];
  for (final item in items) {
    if (hospitalDay(item.startAt) != day) continue;
    final time = hospitalTime(item.startAt);
    final start = (time.hour * 60 + time.minute).toDouble();
    final duration = item.endAt.difference(item.startAt).inSeconds / 60;
    entries.add(
      TimetableEntry(
        item,
        start,
        math.min(1440, start + math.max(1, duration)),
      ),
    );
  }
  entries.sort((a, b) {
    final order = a.startMinute.compareTo(b.startMinute);
    return order != 0 ? order : a.appointment.id.compareTo(b.appointment.id);
  });
  var group = <TimetableEntry>[];
  var laneEnds = <double>[];
  var groupEnd = -1.0;
  void finishGroup() {
    for (final entry in group) {
      entry.columns = laneEnds.length;
    }
  }

  for (final entry in entries) {
    if (entry.startMinute >= groupEnd) {
      finishGroup();
      group = [];
      laneEnds = [];
    }
    var lane = laneEnds.indexWhere((end) => end <= entry.startMinute);
    if (lane == -1) {
      lane = laneEnds.length;
      laneEnds.add(entry.endMinute);
    } else {
      laneEnds[lane] = entry.endMinute;
    }
    entry.column = lane;
    group.add(entry);
    groupEnd = group.map((entry) => entry.endMinute).reduce(math.max);
  }
  finishGroup();
  return entries;
}
