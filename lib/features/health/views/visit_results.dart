import 'package:flutter/material.dart';

import '../../../app_data.dart';
import '../../../design.dart';
import '../repositories/health_repository.dart';
import '../services/medication_alarms.dart';
import 'schedule_screen.dart';
import 'visit_document_screen.dart';

/// Clinical sections inside the appointment. Only an attachment or schedule
/// editor opens a new route.
class VisitResults extends StatelessWidget {
  const VisitResults({
    super.key,
    required this.store,
    required this.results,
    required this.reload,
  });
  final AppStore store;
  final VisitData results;
  final Future<void> Function() reload;

  Future<void> _edit(BuildContext context, Json med, Json? schedule) async {
    final saved = await Navigator.push<ScheduleResult>(
      context,
      MaterialPageRoute(
        builder: (_) => ScheduleScreen(
          repository: store.dependencies.health,
          medicine: med,
          schedule: schedule,
          today: store.today,
          patientId: store.patient!.id,
        ),
      ),
    );
    if (!context.mounted || saved == null) return;
    final access = store.today.access;
    final removed = saved == ScheduleResult.removed;
    final action = removed
        ? 'Đã xóa lịch dùng thuốc.'
        : 'Đã lưu lịch dùng thuốc.';
    showAppMessage(
      context,
      removed && access != ReminderAccess.failed
          ? '$action Đơn thuốc được giữ nguyên.'
          : '$action ${access.label}',
    );
    await reload();
  }

  @override
  Widget build(BuildContext context) {
    final encounter = results.encounter!;
    final orders = rows(encounter['orders'] ?? []);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (orders.isNotEmpty || results.files.isNotEmpty) ...[
          const SectionHeading('Kết quả khám bệnh'),
          _documents(context, orders),
        ],
        for (final plan in results.plans) ...[
          const SectionHeading('Kế hoạch chăm sóc'),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(plan['title'].toString(), style: AppText.cardTitle),
                if (_text(plan['summary']) case final summary?)
                  Text(summary, style: AppText.body),
                if (_dateRange(plan['effectiveFrom'], plan['effectiveTo'])
                    case final range?)
                  Text(range, style: AppText.small),
                for (final entry in _orderedItems(
                  plan,
                ).where((it) => it['status'] != 'CANCELLED')) ...[
                  const Divider(height: 20, color: AppColors.border),
                  Text(entry['title'].toString(), style: AppText.label),
                  if (_text(entry['description']) case final text?)
                    Text(text, style: AppText.body),
                  if (entry['status'] == 'COMPLETED')
                    const Text('Đã hoàn thành', style: AppText.small)
                  else if (DateTime.tryParse(entry['dueAt']?.toString() ?? '')
                      case final due?)
                    Text(
                      'Hạn · ${formatDate(clinicTime(due))}',
                      style: AppText.small,
                    ),
                ],
              ],
            ),
          ),
        ],
        if (results.prescriptions.isNotEmpty) ...[
          const SectionHeading('Đơn thuốc'),
          for (final (i, rx) in results.prescriptions.indexed) ...[
            if (i > 0) const SizedBox(height: 12),
            _prescription(context, rx),
          ],
        ],
        if (orders.isEmpty &&
            results.files.isEmpty &&
            results.plans.isEmpty &&
            results.prescriptions.isEmpty &&
            results.errors.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 16),
            child: Text('Chưa có kết quả được công bố.', style: AppText.body),
          ),
        for (final entry in results.errors.entries)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: ErrorCard('${entry.key} · ${entry.value}', onRetry: reload),
          ),
      ],
    );
  }

  Widget _documents(BuildContext context, List<Json> orders) {
    final remaining = results.files.where((f) => !f.report).toList();
    final documents = <Widget>[
      for (final report in results.files.where((f) => f.report))
        _file(context, report.name, report),
    ];
    for (final order in orders) {
      final result = order['structuredResult'];
      final id = result is Map ? result['fileId'] : null;
      final fileName = result is Map ? result['fileName'] : null;
      final matches = remaining
          .where(
            (f) => id != null
                ? f.id == id
                : fileName != null && f.name == fileName,
          )
          .toList();
      final file = matches.length == 1 ? matches.first : null;
      remaining.remove(file);
      final name =
          results.serviceNames[order['catalogServiceId']] ??
          _text(
            order['catalogServiceName'] ??
                order['serviceName'] ??
                order['testName'],
          ) ??
          switch (order['stageCode']) {
            'ULTRASOUND' || 'IMAGING' => 'Siêu âm và chẩn đoán hình ảnh',
            'LAB_TEST' || 'LAB' => 'Xét nghiệm',
            _ => 'Dịch vụ cận lâm sàng',
          };
      documents.add(_file(context, name, file));
    }
    for (final file in remaining) {
      documents.add(_file(context, file.name, file));
    }
    return Panel(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (final (index, doc) in documents.indexed) ...[
            if (index > 0)
              const Divider(height: 1, indent: 62, color: AppColors.border),
            doc,
          ],
        ],
      ),
    );
  }

  Widget _file(BuildContext context, String title, VisitDocument? file) =>
      InkWell(
        onTap: file == null
            ? null
            : () => Navigator.push<void>(
                context,
                MaterialPageRoute(
                  builder: (_) => VisitDocumentScreen(
                    repository: store.dependencies.health,
                    document: file,
                  ),
                ),
              ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(
            children: [
              IconTile(
                file?.report == true
                    ? Icons.assignment_outlined
                    : Icons.science_outlined,
                size: 36,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: AppText.cardTitle.copyWith(
                    color: file == null ? AppColors.brandSlate : AppColors.ink,
                  ),
                ),
              ),
              if (file != null)
                const Icon(
                  Icons.chevron_right,
                  color: AppColors.blue,
                  size: 20,
                ),
            ],
          ),
        ),
      );

  Widget _prescription(BuildContext context, Json rx) {
    final replaced = results.isReplaced(rx);
    final issued = !replaced && rx['status'] == 'ISSUED';
    final items = _orderedItems(rx);
    return Panel(
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!issued) ...[
            Text(
              replaced ? 'Đơn đã được thay thế' : 'Đơn đã hủy',
              style: AppText.cardTitle,
            ),
            if (_text(rx['cancelReason']) case final reason?)
              Text(reason, style: AppText.body),
            const SizedBox(height: 6),
          ],
          for (final (index, med) in items.indexed) ...[
            if (index > 0) const Divider(height: 20, color: AppColors.border),
            _medicine(context, index, med, issued),
          ],
        ],
      ),
    );
  }

  Widget _medicine(BuildContext context, int index, Json med, bool issued) {
    final schedule = results.schedules[med['id']];
    final name = _text(med['medicationName']) ?? 'Thuốc trong đơn';
    final strength = _text(med['strength']);
    String normalized(String text) =>
        text.toLowerCase().replaceAll(RegExp(r'\s+'), '');
    final showStrength =
        strength != null &&
        !RegExp('(?:^|[^0-9])${RegExp.escape(normalized(strength))}')
            .hasMatch(normalized(name));
    final details = [
      med['dose'],
      med['route'],
      med['frequency'],
      if (med['durationDays'] != null) '${med['durationDays']} ngày',
    ].map(_text).whereType<String>().join(' · ');
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 13,
          backgroundColor: AppColors.blueSoft,
          child: Text(
            '${index + 1}',
            style: AppText.label.copyWith(color: AppColors.blue),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                showStrength ? '$name · $strength' : name,
                style: AppText.cardTitle,
              ),
              if (issued) ...[
                const SizedBox(height: 5),
                if (details.isNotEmpty) Text(details, style: AppText.body),
                if (_text(med['instruction']) case final instruction?)
                  Text(instruction, style: AppText.body),
                if (schedule?['times'] case final List times)
                  Text('Giờ dùng · ${times.join(', ')}', style: AppText.label),
                if (_dateRange(schedule?['startDate'], schedule?['endDate'])
                    case final range?)
                  Text(range, style: AppText.small),
                if (results.schedulesAvailable)
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      alignment: Alignment.centerLeft,
                    ),
                    icon: const Icon(Icons.alarm_outlined, size: 18),
                    onPressed: () => _edit(context, med, schedule),
                    label: Text(
                      schedule == null
                          ? 'Đặt lịch dùng thuốc'
                          : 'Sửa lịch dùng thuốc',
                    ),
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

List<Json> _orderedItems(Json parent) {
  final items = rows(parent['items'] ?? []);
  return items..sort(
    (a, b) => ((a['sortOrder'] as int?) ?? 0).compareTo(
      (b['sortOrder'] as int?) ?? 0,
    ),
  );
}

String? _dateRange(Object? from, Object? to) {
  final start = DateTime.tryParse(from?.toString() ?? '');
  final end = DateTime.tryParse(to?.toString() ?? '');
  if (start == null) return end == null ? null : 'Đến ${formatDate(end)}';
  if (end == null) return 'Từ ${formatDate(start)}';
  return '${formatDate(start)} – ${formatDate(end)}';
}

String? _text(Object? value) {
  final s = value?.toString().trim();
  return s == null || s.isEmpty ? null : s;
}
