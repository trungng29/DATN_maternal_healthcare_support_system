import '../../../core/network/json_response.dart';

class AppNotice {
  const AppNotice({
    required this.id,
    required this.category,
    required this.title,
    required this.body,
    required this.createdAt,
    this.readAt,
    this.resourceType,
    this.resourceId,
  });
  final String id;
  final String category;
  final String title;
  final String body;
  final DateTime createdAt;
  final DateTime? readAt;
  final String? resourceType;
  final String? resourceId;
  bool get unread => readAt == null;
  factory AppNotice.fromJson(Map<String, dynamic> json) => AppNotice(
    id: json['id'] as String,
    category: json['category'] as String,
    title: json['title'] as String,
    body: json['body'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
    readAt: json['readAt'] == null
        ? null
        : DateTime.parse(json['readAt'] as String).toLocal(),
    resourceType: json['resourceType'] as String?,
    resourceId: json['resourceId'] as String?,
  );
}

class InboxPage {
  const InboxPage(this.items, this.page, this.pageSize, this.total);
  final List<AppNotice> items;
  final int page;
  final int pageSize;
  final int total;
  factory InboxPage.fromJson(Map<String, dynamic> json) => InboxPage(
    (json['items'] as List)
        .map((item) => AppNotice.fromJson(jsonObject(item)))
        .toList(),
    json['page'] as int,
    json['pageSize'] as int,
    json['total'] as int,
  );
}
