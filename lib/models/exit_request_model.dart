import 'json_helpers.dart';

class ExitRequestModel {
  const ExitRequestModel({
    required this.id,
    this.employeeId = '',
    this.employeeName = '',
    this.department = '',
    this.lastWorkingDate = '',
    this.reason = '',
    this.status = 'pending',
    this.createdAt = '',
    this.raw = const {},
  });

  final String id;
  final String employeeId;
  final String employeeName;
  final String department;
  final String lastWorkingDate;
  final String reason;
  final String status;
  final String createdAt;
  final Map<String, dynamic> raw;

  factory ExitRequestModel.fromJson(Map<String, dynamic> json) {
    return ExitRequestModel(
      id: JsonHelpers.asString(json, ['id', '_id']),
      employeeId: JsonHelpers.asString(json, ['employeeId', 'empId']),
      employeeName: JsonHelpers.asString(json, ['employeeName', 'name']),
      department: JsonHelpers.asString(json, ['department']),
      lastWorkingDate: JsonHelpers.asString(json, ['lastWorkingDate', 'exitDate', 'lwd']),
      reason: JsonHelpers.asString(json, ['reason', 'notes']),
      status: JsonHelpers.asString(json, ['status'], fallback: 'pending'),
      createdAt: JsonHelpers.asString(json, ['createdAt']),
      raw: json,
    );
  }
}
