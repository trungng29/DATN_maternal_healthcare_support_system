import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../../core/utils/formatters.dart';
import '../repositories/health_repository.dart';

const maxReminders = 400;
const _channel = 'taman_medication_v1';
const _marker = 'medication.v1';
const _owner = 'taman.reminder.owner.v1';

/// One finite, one-shot notification per minute, even for concurrent medicines.
/// The extra entry tells the UI when more dates remain outside the window.
List<DateTime> reminderTimes(List<MedicationSlot> slots, DateTime now) {
  final result = SplayTreeSet<DateTime>();
  final today = clinicMidnight(now);
  for (final slot in slots) {
    if (!RegExp(r'^([01]\d|2[0-3]):[0-5]\d$').hasMatch(slot.time)) continue;
    final first = DateTime.parse('${slot.start}T00:00:00+07:00');
    final last = DateTime.parse('${slot.end}T00:00:00+07:00');
    final parts = slot.time.split(':').map(int.parse).toList();
    final offset = Duration(hours: parts.first, minutes: parts.last);
    for (
      var day = first.isBefore(today) ? today : first;
      !day.isAfter(last);
      day = day.add(const Duration(days: 1))
    ) {
      final instant = day.add(offset);
      if (!instant.isAfter(now)) continue;
      if (result.length > maxReminders && !instant.isBefore(result.last)) break;
      result.add(instant);
      if (result.length > maxReminders + 1) result.remove(result.last);
    }
  }
  return result.toList();
}

enum ReminderAccess {
  off,
  blocked,
  imprecise,
  ready,
  unavailable,
  silent,
  limited,
  failed,
}

extension ReminderMessage on ReminderAccess {
  String get label => switch (this) {
    ReminderAccess.off => 'Chưa bật nhắc thuốc trên thiết bị này.',
    ReminderAccess.blocked =>
      'Thông báo đang tắt. Hãy cho phép thông báo trong cài đặt ứng dụng.',
    ReminderAccess.imprecise =>
      'Chưa cho phép báo thức chính xác. Thông báo có thể đến muộn.',
    ReminderAccess.ready =>
      'Đã bật nhắc đúng giờ. Âm thanh theo cài đặt điện thoại.',
    ReminderAccess.silent =>
      'Kênh nhắc thuốc đang tắt hoặc im lặng. Kiểm tra cài đặt thông báo.',
    ReminderAccess.unavailable =>
      'Thiết bị này chỉ hiển thị lịch trong ứng dụng.',
    ReminderAccess.limited =>
      'Chỉ đặt 400 mốc gần nhất. Mở lại ứng dụng để cập nhật các mốc sau.',
    ReminderAccess.failed =>
      'Chưa đồng bộ được chuông nhắc. Hãy kiểm tra kết nối và thử lại.',
  };
}

class MedicationAlarms {
  final _storage = const FlutterSecureStorage();
  bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  AndroidFlutterLocalNotificationsPlugin? get _android => supported
      ? FlutterLocalNotificationsPlugin()
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
      : null;
  Future<void> _tail = Future.value();

  Future<bool> enabled(String patientId) async {
    if (!supported) return false;
    try {
      return await _storage.read(key: _owner) == patientId;
    } catch (_) {
      return false;
    }
  }

  Future<ReminderAccess> permissions({bool request = false}) async {
    try {
      final plugin = _android;
      if (plugin == null) return ReminderAccess.unavailable;
      if (await plugin.areNotificationsEnabled() != true &&
          (!request || await plugin.requestNotificationsPermission() != true)) {
        return ReminderAccess.blocked;
      }
      if (await plugin.canScheduleExactNotifications() != true &&
          (!request || await plugin.requestExactAlarmsPermission() != true)) {
        return ReminderAccess.imprecise;
      }
      final channels = await plugin.getNotificationChannels();
      final channel = channels?.where((c) => c.id == _channel).firstOrNull;
      if (channel != null &&
          (!channel.playSound ||
              channel.importance.index < Importance.defaultImportance.index)) {
        return ReminderAccess.silent;
      }
      return ReminderAccess.ready;
    } catch (_) {
      return ReminderAccess.failed;
    }
  }

  /// Serialize cancellation and scheduling so logout always wins a late save.
  Future<ReminderAccess> sync(
    String patientId,
    List<MedicationSlot> slots, {
    bool? enable,
  }) {
    final task = _tail.then((_) async {
      try {
        final plugin = _android;
        if (plugin == null) return ReminderAccess.unavailable;
        if (enable != null) {
          await _storage.write(key: _owner, value: enable ? patientId : null);
        }
        final active = await enabled(patientId);
        final access = active ? await permissions() : ReminderAccess.off;
        final exact =
            access == ReminderAccess.ready || access == ReminderAccess.silent;
        final canPost = exact || access == ReminderAccess.imprecise;
        final times = canPost
            ? reminderTimes(slots, DateTime.now())
            : <DateTime>[];
        final planned = {
          for (final instant in times.take(maxReminders))
            instant.millisecondsSinceEpoch ~/ 60000: instant,
        };
        final payload = '$_marker:$exact';
        for (final request in await plugin.pendingNotificationRequests()) {
          if (request.payload?.startsWith('$_marker:') != true) continue;
          if (request.payload == payload &&
              planned.remove(request.id) != null) {
            continue;
          }
          await plugin.cancel(id: request.id);
        }
        if (!active || slots.isEmpty) {
          // Delivered reminders are no longer included in the pending list.
          // Keep unrelated appointment and payment notifications intact.
          for (final shown in await plugin.getActiveNotifications()) {
            if (shown.channelId == _channel && shown.id != null) {
              await plugin.cancel(id: shown.id!, tag: shown.tag);
            }
          }
        }
        for (final entry in planned.entries) {
          if (!entry.value.isAfter(DateTime.now())) continue;
          await plugin.zonedSchedule(
            id: entry.key,
            scheduledDate: tz.TZDateTime.from(entry.value, tz.UTC),
            scheduleMode: exact
                ? AndroidScheduleMode.exactAllowWhileIdle
                : AndroidScheduleMode.inexactAllowWhileIdle,
            title: 'Đến giờ dùng thuốc',
            body: 'Mở Tâm An để xem lịch dùng thuốc đã lưu.',
            payload: payload,
            notificationDetails: const AndroidNotificationDetails(
              _channel,
              'Nhắc dùng thuốc',
              channelDescription: 'Lịch bạn đã đặt theo đơn thuốc',
              importance: Importance.high,
              priority: Priority.high,
              icon: 'ic_notification',
              category: AndroidNotificationCategory.reminder,
              visibility: NotificationVisibility.private,
              playSound: true,
            ),
          );
        }
        return times.length > maxReminders && access == ReminderAccess.ready
            ? ReminderAccess.limited
            : access;
      } catch (_) {
        return ReminderAccess.failed;
      }
    });
    _tail = task.then((_) {});
    return task;
  }

  Future<void> clear() async {
    await sync('', const [], enable: false);
  }
}
