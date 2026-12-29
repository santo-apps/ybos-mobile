import 'json_helpers.dart';

class PayslipModel {
  const PayslipModel({
    required this.id,
    this.employeeId = '',
    this.employeeCode = '',
    this.employeeName = '',
    this.department = '',
    this.designation = '',
    this.period = '',
    this.month = '',
    this.year = '',
    this.basicSalary = 0,
    this.hra = 0,
    this.allowances = 0,
    this.bonus = 0,
    this.tax = 0,
    this.pf = 0,
    this.grossPay = 0,
    this.deductions = 0,
    this.netPay = 0,
    this.currency = '',
    this.status = '',
    this.paidDate = '',
    this.paymentMethod = '',
    this.earningsItems = const [],
    this.deductionItems = const [],
    this.raw = const {},
  });

  final String id;
  final String employeeId;
  final String employeeCode;
  final String employeeName;
  final String department;
  final String designation;
  final String period;
  final String month;
  final String year;
  final double basicSalary;
  final double hra;
  final double allowances;
  final double bonus;
  final double tax;
  final double pf;
  final double grossPay;
  final double deductions;
  final double netPay;
  final String currency;
  final String status;
  final String paidDate;
  final String paymentMethod;
  final List<Map<String, dynamic>> earningsItems;
  final List<Map<String, dynamic>> deductionItems;
  final Map<String, dynamic> raw;

  String get displayPeriod {
    if (period.isNotEmpty) return period;
    return [month, year].where((s) => s.isNotEmpty).join(' ');
  }

  factory PayslipModel.fromJson(Map<String, dynamic> json) {
    return PayslipModel(
      id: JsonHelpers.asString(json, ['id', '_id']),
      employeeId: JsonHelpers.asString(json, ['employeeId', 'empId']),
      employeeCode: JsonHelpers.asString(json, ['employeeCode', 'empCode', 'code']),
      employeeName: JsonHelpers.asString(json, ['employeeName', 'name']),
      department: JsonHelpers.asString(json, ['department', 'departmentName']),
      designation: JsonHelpers.asString(json, ['designation', 'jobTitle', 'role']),
      period: JsonHelpers.asString(json, ['period', 'payPeriod']),
      month: JsonHelpers.asString(json, ['month']),
      year: JsonHelpers.asString(json, ['year']),
      basicSalary: JsonHelpers.asDouble(json, ['basicSalary', 'basic', 'basePay']),
      hra: JsonHelpers.asDouble(json, ['hra', 'houseRentAllowance']),
      allowances: JsonHelpers.asDouble(json, ['allowances', 'otherAllowances', 'specialAllowance']),
      bonus: JsonHelpers.asDouble(json, ['bonus', 'incentive', 'variablePay']),
      tax: JsonHelpers.asDouble(json, ['tax', 'tds', 'incomeTax']),
      pf: JsonHelpers.asDouble(json, ['pf', 'providentFund', 'retirement']),
      grossPay: JsonHelpers.asDouble(json, ['grossPay', 'grossSalary', 'gross']),
      deductions: JsonHelpers.asDouble(json, ['deductions', 'totalDeductions']),
      netPay: JsonHelpers.asDouble(json, ['netPay', 'netSalary', 'net']),
      currency: JsonHelpers.asString(json, ['currency']),
      status: JsonHelpers.asString(json, ['status']),
      paidDate: JsonHelpers.asString(json, ['paidDate', 'payDate', 'createdAt']),
      paymentMethod: JsonHelpers.asString(json, ['paymentMethod', 'bankName', 'mode']),
      earningsItems: JsonHelpers.asMapList(json, ['earnings', 'earningsBreakdown']),
      deductionItems: JsonHelpers.asMapList(json, ['deductionsList', 'deductionBreakdown']),
      raw: json,
    );
  }
}

class PayrollModel {
  const PayrollModel({
    required this.id,
    this.period = '',
    this.employeeName = '',
    this.department = '',
    this.totalGross = 0,
    this.totalDeductions = 0,
    this.totalNet = 0,
    this.status = '',
    this.raw = const {},
  });

  final String id;
  final String period;
  final String employeeName;
  final String department;
  final double totalGross;
  final double totalDeductions;
  final double totalNet;
  final String status;
  final Map<String, dynamic> raw;

  factory PayrollModel.fromJson(Map<String, dynamic> json) {
    return PayrollModel(
      id: JsonHelpers.asString(json, ['id', '_id']),
      period: JsonHelpers.asString(json, ['period', 'payPeriod', 'month']),
      employeeName: JsonHelpers.asString(json, ['employeeName', 'name']),
      department: JsonHelpers.asString(json, ['department']),
      totalGross: JsonHelpers.asDouble(json, ['totalGross', 'grossPay', 'gross']),
      totalDeductions: JsonHelpers.asDouble(json, ['totalDeductions', 'deductions']),
      totalNet: JsonHelpers.asDouble(json, ['totalNet', 'netPay', 'net', 'amount']),
      status: JsonHelpers.asString(json, ['status']),
      raw: json,
    );
  }
}
