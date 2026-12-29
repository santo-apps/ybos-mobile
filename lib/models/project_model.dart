import 'json_helpers.dart';

class ProjectModel {
  const ProjectModel({
    required this.id,
    required this.name,
    this.code = '',
    this.description = '',
    this.status = '',
    this.priority = '',
    this.managerName = '',
    this.clientName = '',
    this.startDate = '',
    this.endDate = '',
    this.progress = 0,
    this.budget,
    this.spent,
    this.margin,
    this.billRate,
    this.costRate,
    this.teamMembers = const [],
    this.raw = const {},
  });

  final String id;
  final String name;
  final String code;
  final String description;
  final String status;
  final String priority;
  final String managerName;
  final String clientName;
  final String startDate;
  final String endDate;
  final double progress;
  final double? budget;
  final double? spent;
  final double? margin;
  final double? billRate;
  final double? costRate;
  final List<String> teamMembers;
  final Map<String, dynamic> raw;

  factory ProjectModel.fromJson(Map<String, dynamic> json) {
    return ProjectModel(
      id: JsonHelpers.asString(json, ['id', '_id', 'projectId']),
      name: JsonHelpers.asString(json, ['name', 'title', 'projectName']),
      code: JsonHelpers.asString(json, ['code', 'projectCode']),
      description: JsonHelpers.asString(json, ['description']),
      status: JsonHelpers.asString(json, ['status']),
      priority: JsonHelpers.asString(json, ['priority']),
      managerName: JsonHelpers.asString(json, ['managerName', 'projectManager', 'leadName']),
      clientName: JsonHelpers.asString(json, ['clientName', 'customerName', 'client']),
      startDate: JsonHelpers.asString(json, ['startDate']),
      endDate: JsonHelpers.asString(json, ['endDate', 'dueDate', 'targetDate']),
      progress: JsonHelpers.asDouble(json, ['progress', 'completionPercent']),
      budget: JsonHelpers.asNullableDouble(json, ['budget', 'plannedBudget', 'totalBudget']),
      spent: JsonHelpers.asNullableDouble(json, ['spent', 'actualCost', 'actualSpend']),
      margin: JsonHelpers.asNullableDouble(json, ['margin', 'profitMargin']),
      billRate: JsonHelpers.asNullableDouble(json, ['billRate', 'billingRate']),
      costRate: JsonHelpers.asNullableDouble(json, ['costRate']),
      teamMembers: JsonHelpers.asStringList(json, ['teamMembers', 'members', 'assignees']),
      raw: json,
    );
  }
}
