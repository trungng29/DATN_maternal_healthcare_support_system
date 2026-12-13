import 'package:flutter/material.dart';
import 'package:maternal_health_care/app_data.dart';
import 'package:maternal_health_care/design.dart';
import 'package:maternal_health_care/queue_widgets.dart';

class QueueSection extends StatelessWidget {
  const QueueSection({
    super.key,
    required this.store,
    this.compact = false,
    this.onFollow,
  });
  final AppStore store;
  final bool compact;
  final VoidCallback? onFollow;
  @override
  Widget build(BuildContext context) {
    final journey = store.queue;
    final updatedAt = store.queueUpdatedAt == null
        ? null
        : Text(
            'Cập nhật lúc ${formatTime(store.queueUpdatedAt!)}${store.queueError != null ? ' · Dữ liệu lần tải trước' : ''}',
            textAlign: TextAlign.center,
            style: AppText.small,
          );
    final tickets = journey?.tickets ?? <QueueTicket>[];
    final active = tickets
        .where(
          (ticket) => const {
            'TICKET_STATE_WAITING',
            'TICKET_STATE_CALLED',
            'TICKET_STATE_IN_SERVICE',
          }.contains(ticket.state),
        )
        .toList();
    final visible = compact
        ? (active.isNotEmpty ? active : tickets).take(1)
        : tickets;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (store.queueError != null) ...[
          ErrorCard(
            store.queueError!,
            onRetry: store.refreshQueue,
            footer: journey == null ? updatedAt : null,
          ),
          const SizedBox(height: 12),
        ],
        if (store.queueLoading && !store.queueLoaded)
          const SkeletonList(count: 1)
        else if (journey == null && store.queueError == null)
          QueueCard(footer: updatedAt, compact: compact, onFollow: onFollow)
        else if (journey != null) ...[
          if (tickets.isEmpty)
            QueueCard(
              preparing: true,
              compact: compact,
              footer: updatedAt,
              onFollow: onFollow,
            ),
          for (final ticket in visible)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: QueueCard(
                ticket: ticket,
                compact: compact,
                footer: updatedAt,
                onFollow: onFollow,
              ),
            ),
        ],
        if (store.queueLoading && store.queueLoaded)
          const Padding(
            padding: EdgeInsets.only(top: 10),
            child: LinearProgressIndicator(),
          ),
      ],
    );
  }
}
