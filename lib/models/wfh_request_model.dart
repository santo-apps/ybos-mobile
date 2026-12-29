import 'json_helpers.dart';

class WfhRequestModel {
  const WfhRequestModel({
    required this.id,
    this.employeeId = '',
    this.employeeName = '',
    this.date = '',
    this.reason = '',
    this.status = 'pending_approval',
    this.approvedBy = '',
    this.createdAt = '',
    this.raw = const {},
  });

  final String id;
  final String employeeId;
  final String employeeName;
  final String date;
  final String reason;
  final String status;
  final String approvedBy;
  final String createdAt;
  final Map<String, dynamic> raw;

  bool get isPending {
    final s = status.toLowerCase();
    return s.contains('pending');
  }

  factory WfhRequestModel.fromJson(Map<String, dynamic> json) {
    return WfhRequestModel(
      id: JsonHelpers.asString(json, ['id', '_id']),
      employeeId: JsonHelpers.asString(json, ['employeeId', 'empId']),
      employeeName: JsonHelpers.asString(json, ['employeeName', 'requesterName']),
      date: JsonHelpers.asString(json, ['date', 'wfhDate']),
      reason: JsonHelpers.asString(json, ['reason', 'notes']),
      status: JsonHelpers.asString(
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
