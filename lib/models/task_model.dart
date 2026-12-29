import 'json_helpers.dart';

class TaskModel {
  const TaskModel({
    required this.id,
    required this.title,
    this.projectId = '',
    this.projectName = '',
    this.description = '',
    this.status = 'todo',
    this.priority = 'medium',
    this.assigneeId = '',
    this.assigneeName = '',
    this.assigneeEmail = '',
    this.dueDate = '',
    this.progress = 0,
    this.estimatedHours = 0,
    this.loggedHours = 0,
    this.subtasks = const [],
    this.checklists = const [],
    this.sprintId = '',
    this.epicId = '',
    this.raw = const {},
  });

  final String id;
  final String title;
  final String projectId;
  final String projectName;
  final String description;
  final String status;
  final String priority;
  final String assigneeId;
  final String assigneeName;
  final String assigneeEmail;
  final String dueDate;
  final double progress;
  final double estimatedHours;
  final double loggedHours;
  final List<Map<String, dynamic>> subtasks;
  final List<Map<String, dynamic>> checklists;
  final String sprintId;
  final String epicId;
  final Map<String, dynamic> raw;

  bool isAssignedTo({
    required String userId,
    required String userName,
    required String userEmail,
    String? employeeId,
  }) {
    final normId = userId.trim().toLowerCase();
    final normEmp = (employeeId ?? '').trim().toLowerCase();
    final normName = userName.trim().toLowerCase();
    final normEmail = userEmail.trim().toLowerCase();

    if (assigneeId.isNotEmpty) {
      final aId = assigneeId.trim().toLowerCase();
      if ((normId.isNotEmpty && aId == normId) ||
          (normEmp.isNotEmpty && aId == normEmp)) {
        return true;
      }
    }
    if (assigneeEmail.isNotEmpty &&
        normEmail.isNotEmpty &&
        assigneeEmail.trim().toLowerCase() == normEmail) {
      return true;
    }
    if (assigneeName.isNotEmpty &&
        normName.isNotEmpty &&
        assigneeName.trim().toLowerCase() == normName) {
      return true;
    }
    return false;
  }

  factory TaskModel.fromJson(Map<String, dynamic> json) {
    return TaskModel(
      id: JsonHelpers.asString(json, ['id', '_id', 'taskId']),
      title: JsonHelpers.asString(json, ['title', 'name', 'taskName']),
      projectId: JsonHelpers.asString(json, ['projectId']),
      projectName: JsonHelpers.asString(json, ['projectName']),
      description: JsonHelpers.asString(json, ['description']),
      status: JsonHelpers.asString(json, ['status'], fallback: 'todo'),
      priority: JsonHelpers.asString(json, ['priority'], fallback: 'medium'),
      assigneeId: JsonHelpers.asString(json, ['assigneeId', 'assignedToId']),
      assigneeName: JsonHelpers.asString(json, ['assigneeName', 'assignee', 'assignedTo']),
      assigneeEmail: JsonHelpers.asString(json, ['assigneeEmail']),
      dueDate: JsonHelpers.asString(json, ['dueDate', 'endDate']),
      progress: JsonHelpers.asDouble(json, ['progress', 'completionPercent']),
      estimatedHours: JsonHelpers.asDouble(json, ['estimatedHours', 'estimate']),
      loggedHours: JsonHelpers.asDouble(json, ['loggedHours', 'actualHours']),
      subtasks: JsonHelpers.asMapList(json, ['subtasks']),
      checklists: JsonHelpers.asMapList(json, ['checklists', 'checklist']),
      sprintId: JsonHelpers.asString(json, ['sprintId']),
      epicId: JsonHelpers.asString(json, ['epicId']),
      raw: json,
    );
  }
}
