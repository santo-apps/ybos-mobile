import 'json_helpers.dart';

class TimeLogModel {
  const TimeLogModel({
    required this.id,
    this.projectId = '',
    this.projectName = '',
    this.taskId = '',
    this.taskTitle = '',
    this.userId = '',
    this.userName = '',
    this.date = '',
    this.hours = 0,
    this.description = '',
    this.billable = false,
    this.status = '',
    this.raw = const {},
  });

  final String id;
  final String projectId;
  final String projectName;
  final String taskId;
  final String taskTitle;
  final String userId;
  final String userName;
  final String date;
  final double hours;
  final String description;
  final bool billable;
  final String status;
  final Map<String, dynamic> raw;

  factory TimeLogModel.fromJson(Map<String, dynamic> json) {
    return TimeLogModel(
      id: JsonHelpers.asString(json, ['id', '_id']),
      projectId: JsonHelpers.asString(json, ['projectId']),
      projectName: JsonHelpers.asString(json, ['projectName']),
      taskId: JsonHelpers.asString(json, ['taskId']),
      taskTitle: JsonHelpers.asString(json, ['taskTitle', 'taskName']),
      userId: JsonHelpers.asString(json, ['userId', 'employeeId']),
      userName: JsonHelpers.asString(json, ['userName', 'employeeName', 'loggedBy']),
      date: JsonHelpers.asString(json, ['date', 'logDate']),
      hours: JsonHelpers.asDouble(json, ['hours', 'durationHours', 'duration']),
      description: JsonHelpers.asString(json, ['description', 'notes', 'workSummary']),
      billable: JsonHelpers.asBool(json, ['billable', 'isBillable']),
      status: JsonHelpers.asString(json, ['status']),
      raw: json,
    );
  }
}
