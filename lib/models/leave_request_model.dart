import 'json_helpers.dart';

class LeaveRequestModel {
  const LeaveRequestModel({
    required this.id,
    this.employeeId = '',
    this.employeeName = '',
    this.leaveType = '',
    this.startDate = '',
    this.endDate = '',
    this.days = 1,
    this.reason = '',
    this.approvalStatus = 'pending_approval',
    this.approvedBy = '',
    this.createdAt = '',
    this.raw = const {},
  });

  final String id;
  final String employeeId;
  final String employeeName;
  final String leaveType;
  final String startDate;
  final String endDate;
  final double days;
  final String reason;
  final String approvalStatus;
  final String approvedBy;
  final String createdAt;
  final Map<String, dynamic> raw;

  bool get isPending {
    final s = approvalStatus.toLowerCase();
    return s.contains('pending');
  }

  factory LeaveRequestModel.fromJson(Map<String, dynamic> json) {
    return LeaveRequestModel(
      id: JsonHelpers.asString(json, ['id', '_id']),
      employeeId: JsonHelpers.asString(json, ['employeeId', 'empId']),
      employeeName: JsonHelpers.asString(json, ['employeeName', 'requesterName']),
      leaveType: JsonHelpers.asString(json, ['leaveType', 'type']),
      startDate: JsonHelpers.asString(json, ['startDate', 'fromDate']),
      endDate: JsonHelpers.asString(json, ['endDate', 'toDate']),
      days: JsonHelpers.asDouble(json, ['days', 'durationDays'], fallback: 1),
      reason: JsonHelpers.asString(json, ['reason', 'notes']),
      approvalStatus: JsonHelpers.asString(
        json,
        ['approvalStatus', 'status'],
        fallback: 'pending_approval',
      ),
      approvedBy: JsonHelpers.asString(json, ['approvedBy', 'reviewedBy']),
      createdAt: JsonHelpers.asString(json, ['createdAt']),
      raw: json,
    );
  }
}
