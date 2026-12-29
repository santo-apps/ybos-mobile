import 'json_helpers.dart';

class ReimbursementModel {
  const ReimbursementModel({
    required this.id,
    this.employeeId = '',
    this.employeeName = '',
    this.amount = 0,
    this.currency = '',
    this.category = '',
    this.merchant = '',
    this.description = '',
    this.expenseDate = '',
    this.status = '',
    this.hrStatus = '',
    this.financeStatus = '',
    this.proofFileName = '',
    this.proofMimeType = '',
    this.hasProof = false,
    this.rejectionReason = '',
    this.createdAt = '',
    this.raw = const {},
  });

  final String id;
  final String employeeId;
  final String employeeName;
  final double amount;
  final String currency;
  final String category;
  final String merchant;
  final String description;
  final String expenseDate;
  final String status;
  final String hrStatus;
  final String financeStatus;
  final String proofFileName;
  final String proofMimeType;
  final bool hasProof;
  final String rejectionReason;
  final String createdAt;
  final Map<String, dynamic> raw;

  bool get isPendingHr {
    final s = status.toLowerCase();
    final hr = hrStatus.toLowerCase();
    return s == 'pending' ||
        s == 'pending_hr' ||
        s == 'pending_approval' ||
        s == 'submitted' ||
        (hr.isEmpty && !isHrApproved && !isSettled && !isRejected);
  }

  bool get isHrApproved {
    final s = status.toLowerCase();
    final hr = hrStatus.toLowerCase();
    return s == 'hr_approved' ||
        s == 'pending_finance' ||
        s == 'pending_settlement' ||
        (hr == 'approved' && !isSettled && !isRejected);
  }

  bool get isSettled {
    final s = status.toLowerCase();
    final fin = financeStatus.toLowerCase();
    return s == 'settled' || s == 'paid' || s == 'reimbursed' || fin == 'settled' || fin == 'paid';
  }

  bool get isRejected {
    final s = status.toLowerCase();
    return s.contains('reject');
  }

  String get stageLabel {
    if (isSettled) return 'Settled';
    if (isRejected) return 'Rejected';
    if (isHrApproved) return 'HR Approved • Awaiting Finance';
    return 'Awaiting HR Review';
  }

  factory ReimbursementModel.fromJson(Map<String, dynamic> json) {
    final proofFile = JsonHelpers.asString(json, ['proofFileName', 'receiptFileName']);
    return ReimbursementModel(
      id: JsonHelpers.asString(json, ['id', '_id']),
      employeeId: JsonHelpers.asString(json, ['employeeId', 'empId', 'userId']),
      employeeName: JsonHelpers.asString(json, ['employeeName', 'requesterName', 'submittedByName']),
      amount: JsonHelpers.asDouble(json, ['amount', 'totalAmount']),
      currency: JsonHelpers.asString(json, ['currency']),
      category: JsonHelpers.asString(json, ['category']),
      merchant: JsonHelpers.asString(json, ['merchant', 'vendor']),
      description: JsonHelpers.asString(json, ['description', 'notes']),
      expenseDate: JsonHelpers.asString(json, ['expenseDate', 'date']),
      status: JsonHelpers.asString(json, ['status', 'approvalStatus'], fallback: 'pending_hr'),
      hrStatus: JsonHelpers.asString(json, ['hrStatus', 'hrApprovalStatus']),
      financeStatus: JsonHelpers.asString(json, ['financeStatus', 'settlementStatus']),
      proofFileName: proofFile,
      proofMimeType: JsonHelpers.asString(json, ['proofMimeType', 'mimeType']),
      hasProof: proofFile.isNotEmpty ||
          JsonHelpers.asBool(json, ['hasProof']) ||
          JsonHelpers.asString(json, ['proofDataUrl', 'proofBase64', 'proofUrl']).isNotEmpty,
      rejectionReason: JsonHelpers.asString(json, ['rejectionReason', 'hrRejectionReason', 'financeRejectionReason']),
      createdAt: JsonHelpers.asString(json, ['createdAt']),
      raw: json,
    );
  }
}
