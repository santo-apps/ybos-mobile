import 'json_helpers.dart';

class NotificationModel {
  const NotificationModel({
    required this.id,
    required this.title,
    required this.message,
    this.type = '',
    this.module = '',
    this.entityId = '',
    this.read = false,
    this.severity = 'info',
    this.createdAt = '',
    this.raw = const {},
  });

  final String id;
  final String title;
  final String message;
  final String type;
  final String module;
  final String entityId;
  final bool read;
  final String severity;
  final String createdAt;
  final Map<String, dynamic> raw;

  NotificationModel copyWith({bool? read}) {
    return NotificationModel(
      id: id,
      title: title,
      message: message,
      type: type,
      module: module,
      entityId: entityId,
      read: read ?? this.read,
      severity: severity,
      createdAt: createdAt,
      raw: raw,
    );
  }

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: JsonHelpers.asString(json, ['id', '_id']),
      title: JsonHelpers.asString(json, ['title', 'subject', 'type']),
      message: JsonHelpers.asString(json, ['message', 'body', 'description', 'content']),
      type: JsonHelpers.asString(json, ['type', 'category', 'eventType']),
      module: JsonHelpers.asString(json, ['module', 'domain']),
      entityId: JsonHelpers.asString(json, ['entityId', 'targetId', 'referenceId']),
      read: JsonHelpers.asBool(json, ['read', 'isRead']),
      severity: JsonHelpers.asString(json, ['severity', 'priority'], fallback: 'info'),
      createdAt: JsonHelpers.asString(json, ['createdAt', 'timestamp']),
      raw: json,
    );
  }
}
