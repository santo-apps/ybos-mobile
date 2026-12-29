import 'json_helpers.dart';

class TaskCommentModel {
  const TaskCommentModel({
    required this.id,
    required this.taskId,
    required this.content,
    this.authorId = '',
    this.authorName = '',
    this.authorRole = '',
    this.createdAt = '',
    this.raw = const {},
  });

  final String id;
  final String taskId;
  final String content;
  final String authorId;
  final String authorName;
  final String authorRole;
  final String createdAt;
  final Map<String, dynamic> raw;

  factory TaskCommentModel.fromJson(Map<String, dynamic> json) {
    return TaskCommentModel(
      id: JsonHelpers.asString(json, ['id', '_id', 'commentId']),
      taskId: JsonHelpers.asString(json, ['taskId']),
      content: JsonHelpers.asString(json, ['content', 'body', 'text', 'message', 'comment']),
      authorId: JsonHelpers.asString(json, ['authorId', 'userId']),
      authorName: JsonHelpers.asString(json, ['authorName', 'author', 'userName']),
      authorRole: JsonHelpers.asString(json, ['authorRole']),
      createdAt: JsonHelpers.asString(json, ['createdAt', 'timestamp']),
      raw: json,
    );
  }
}
