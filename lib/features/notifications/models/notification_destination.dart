enum NotificationTarget { inbox, appointment, invoice, queue }

class NotificationDestination {
  const NotificationDestination({
    required this.target,
    this.resourceId,
    this.notificationId,
    this.recipientAccountId,
    this.bindingId,
  });
  final NotificationTarget target;
  final String? resourceId;
  final String? notificationId;
  final String? recipientAccountId;
  final String? bindingId;
  static final _uuid = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
    caseSensitive: false,
  );
  static String? _id(dynamic value) =>
      value is String && _uuid.hasMatch(value) ? value : null;
  factory NotificationDestination.fromData(Map<String, dynamic> data) {
    final id = _id(data['resourceId']);
    return NotificationDestination(
      target: switch (data['resourceType']) {
        'appointment' when id != null => NotificationTarget.appointment,
        'invoice' when id != null => NotificationTarget.invoice,
        'queue' => NotificationTarget.queue,
        _ => NotificationTarget.inbox,
      },
      resourceId: id,
      notificationId: _id(data['notificationId']),
      recipientAccountId: _id(data['recipientAccountId']),
      bindingId: _id(data['bindingId']),
    );
  }
  Map<String, dynamic> toData() => {
    'resourceType': switch (target) {
      NotificationTarget.appointment => 'appointment',
      NotificationTarget.invoice => 'invoice',
      NotificationTarget.queue => 'queue',
      NotificationTarget.inbox => '',
    },
    'resourceId': resourceId,
    'notificationId': notificationId,
    'recipientAccountId': recipientAccountId,
    'bindingId': bindingId,
  };
}
