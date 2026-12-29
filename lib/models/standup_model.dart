import 'json_helpers.dart';

class StandupModel {
  const StandupModel({
    required this.id,
    this.projectId = '',
    this.projectName = '',
    this.userId = '',
    this.userName = '',
    this.date = '',
    this.yesterday = '',
    this.today = '',
    this.blockers = '',
    this.blockerSeverity = 'none',
    this.mood = '',
    this.createdAt = '',
    this.raw = const {},
  });

  final String id;
  final String projectId;
  final String projectName;
  final String userId;
  final String userName;
  final String date;
  final String yesterday;
  final String today;
  final String blockers;
  final String blockerSeverity;
  final String mood;
  final String createdAt;
  final Map<String, dynamic> raw;

  factory StandupModel.fromJson(Map<String, dynamic> json) {
    return StandupModel(
      id: JsonHelpers.asString(json, ['id', '_id']),
      projectId: JsonHelpers.asString(json, ['projectId']),
      projectName: JsonHelpers.asString(json, ['projectName']),
      userId: JsonHelpers.asString(json, ['userId', 'employeeId']),
      userName: JsonHelpers.asString(json, ['userName', 'employeeName', 'memberName', 'authorName']),
      date: JsonHelpers.asString(json, ['date', 'standupDate']),
      yesterday: JsonHelpers.asString(json, ['yesterday', 'completedYesterday', 'doneYesterday']),
      today: JsonHelpers.asString(json, ['today', 'plannedToday', 'planToday']),
      blockers: JsonHelpers.asString(json, ['blockers', 'impediments']),
      blockerSeverity: JsonHelpers.asString(json, ['blockerSeverity', 'severity'], fallback: 'none'),
      mood: JsonHelpers.asString(json, ['mood', 'status']),
      createdAt: JsonHelpers.asString(json, ['createdAt']),
      raw: json,
    );
  }
}
