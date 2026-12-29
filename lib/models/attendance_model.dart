import 'json_helpers.dart';

class AttendanceModel {
  const AttendanceModel({
    required this.id,
    this.employeeId = '',
    this.employeeName = '',
    this.date = '',
    this.clockIn = '',
    this.clockOut = '',
    this.status = '',
    this.location = '',
    this.hoursWorked,
    this.notes = '',
    this.raw = const {},
  });

  final String id;
  final String employeeId;
  final String employeeName;
  final String date;
  final String clockIn;
  final String clockOut;
  final String status;
  final String location;
  final double? hoursWorked;
  final String notes;
  final Map<String, dynamic> raw;

  factory AttendanceModel.fromJson(Map<String, dynamic> json) {
    return AttendanceModel(
      id: JsonHelpers.asString(json, ['id', '_id']),
      employeeId: JsonHelpers.asString(json, ['employeeId', 'empId']),
      employeeName: JsonHelpers.asString(json, ['employeeName', 'name']),
      date: JsonHelpers.asString(json, ['date', 'attendanceDate']),
      clockIn: JsonHelpers.asString(json, ['clockIn', 'checkIn', 'inTime']),
      clockOut: JsonHelpers.asString(json, ['clockOut', 'checkOut', 'outTime']),
      status: JsonHelpers.asString(json, ['status']),
      location: JsonHelpers.asString(json, ['location', 'workLocation']),
      hoursWorked: JsonHelpers.asNullableDouble(json, ['hoursWorked', 'totalHours', 'durationHours']),
      notes: JsonHelpers.asString(json, ['notes', 'remarks']),
      raw: json,
    );
  }
}
