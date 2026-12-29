import 'json_helpers.dart';

class ShiftModel {
  const ShiftModel({
    required this.id,
    this.name = '',
    this.employeeId = '',
    this.employeeName = '',
    this.startTime = '',
    this.endTime = '',
    this.days = '',
    this.effectiveDate = '',
    this.status = '',
    this.raw = const {},
  });

  final String id;
  final String name;
  final String employeeId;
  final String employeeName;
  final String startTime;
  final String endTime;
  final String days;
  final String effectiveDate;
  final String status;
  final Map<String, dynamic> raw;

  factory ShiftModel.fromJson(Map<String, dynamic> json) {
    return ShiftModel(
      id: JsonHelpers.asString(json, ['id', '_id']),
      name: JsonHelpers.asString(json, ['shiftName', 'name', 'shiftType']),
      employeeId: JsonHelpers.asString(json, ['employeeId', 'empId']),
      employeeName: JsonHelpers.asString(json, ['employeeName']),
      startTime: JsonHelpers.asString(json, ['startTime', 'start']),
      endTime: JsonHelpers.asString(json, ['endTime', 'end']),
      days: JsonHelpers.asString(json, ['days', 'workDays']),
      effectiveDate: JsonHelpers.asString(json, ['effectiveDate', 'date']),
      status: JsonHelpers.asString(json, ['status']),
      raw: json,
    );
  }
}
