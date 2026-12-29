import 'json_helpers.dart';

class InvoiceModel {
  const InvoiceModel({
    required this.id,
    this.invoiceNumber = '',
    this.customerName = '',
    this.issueDate = '',
    this.dueDate = '',
    this.amount = 0,
    this.tax = 0,
    this.total = 0,
    this.status = '',
    this.currency = '',
    this.raw = const {},
  });

  final String id;
  final String invoiceNumber;
  final String customerName;
  final String issueDate;
  final String dueDate;
  final double amount;
  final double tax;
  final double total;
  final String status;
  final String currency;
  final Map<String, dynamic> raw;

  factory InvoiceModel.fromJson(Map<String, dynamic> json) {
    final amount = JsonHelpers.asDouble(json, ['amount', 'subtotal', 'subTotal']);
    final total = JsonHelpers.asDouble(json, ['total', 'totalAmount', 'grandTotal'],
        fallback: amount);
    return InvoiceModel(
      id: JsonHelpers.asString(json, ['id', '_id']),
      invoiceNumber: JsonHelpers.asString(json, ['invoiceNumber', 'number', 'code']),
      customerName: JsonHelpers.asString(json, ['customerName', 'clientName', 'customer']),
      issueDate: JsonHelpers.asString(json, ['issueDate', 'date', 'createdAt']),
      dueDate: JsonHelpers.asString(json, ['dueDate']),
      amount: amount,
      tax: JsonHelpers.asDouble(json, ['tax', 'taxAmount']),
      total: total,
      status: JsonHelpers.asString(json, ['status']),
      currency: JsonHelpers.asString(json, ['currency']),
      raw: json,
    );
  }
}

class VendorBillModel {
  const VendorBillModel({
    required this.id,
    this.billNumber = '',
    this.vendorId = '',
    this.vendorName = '',
    this.billDate = '',
    this.dueDate = '',
    this.amount = 0,
    this.status = '',
    this.currency = '',
    this.raw = const {},
  });

  final String id;
  final String billNumber;
  final String vendorId;
  final String vendorName;
  final String billDate;
  final String dueDate;
  final double amount;
  final String status;
  final String currency;
  final Map<String, dynamic> raw;

  factory VendorBillModel.fromJson(Map<String, dynamic> json) {
    return VendorBillModel(
      id: JsonHelpers.asString(json, ['id', '_id']),
      billNumber: JsonHelpers.asString(json, ['billNumber', 'number', 'invoiceNumber']),
      vendorId: JsonHelpers.asString(json, ['vendorId']),
      vendorName: JsonHelpers.asString(json, ['vendorName', 'vendor']),
      billDate: JsonHelpers.asString(json, ['billDate', 'date', 'createdAt']),
      dueDate: JsonHelpers.asString(json, ['dueDate']),
      amount: JsonHelpers.asDouble(json, ['total', 'totalAmount', 'amount']),
      status: JsonHelpers.asString(json, ['status']),
      currency: JsonHelpers.asString(json, ['currency']),
      raw: json,
    );
  }
}

class ExpenseModel {
  const ExpenseModel({
    required this.id,
    this.title = '',
    this.category = '',
    this.merchant = '',
    this.department = '',
    this.date = '',
    this.amount = 0,
    this.status = '',
    this.submittedBy = '',
    this.raw = const {},
  });

  final String id;
  final String title;
  final String category;
  final String merchant;
  final String department;
  final String date;
  final double amount;
  final String status;
  final String submittedBy;
  final Map<String, dynamic> raw;

  factory ExpenseModel.fromJson(Map<String, dynamic> json) {
    return ExpenseModel(
      id: JsonHelpers.asString(json, ['id', '_id']),
      title: JsonHelpers.asString(json, ['title', 'description', 'merchant', 'category']),
      category: JsonHelpers.asString(json, ['category']),
      merchant: JsonHelpers.asString(json, ['merchant', 'vendorName']),
      department: JsonHelpers.asString(json, ['department']),
      date: JsonHelpers.asString(json, ['date', 'expenseDate', 'createdAt']),
      amount: JsonHelpers.asDouble(json, ['amount', 'total']),
      status: JsonHelpers.asString(json, ['status']),
      submittedBy: JsonHelpers.asString(json, ['submittedBy', 'employeeName']),
      raw: json,
    );
  }
}

class BudgetModel {
  const BudgetModel({
    required this.id,
    required this.name,
    this.period = '',
    this.department = '',
    this.allocated = 0,
    this.spent = 0,
    this.status = '',
    this.raw = const {},
  });

  final String id;
  final String name;
  final String period;
  final String department;
  final double allocated;
  final double spent;
  final String status;
  final Map<String, dynamic> raw;

  double get utilization => allocated > 0 ? (spent / allocated).clamp(0.0, 2.0) : 0.0;

  factory BudgetModel.fromJson(Map<String, dynamic> json) {
    return BudgetModel(
      id: JsonHelpers.asString(json, ['id', '_id']),
      name: JsonHelpers.asString(json, ['name', 'budgetName', 'department', 'projectName']),
      period: JsonHelpers.asString(json, ['period', 'fiscalYear', 'quarter']),
      department: JsonHelpers.asString(json, ['department', 'departmentName']),
      allocated: JsonHelpers.asDouble(json, ['allocated', 'budgetAmount', 'amount', 'plannedBudget']),
      spent: JsonHelpers.asDouble(json, ['spent', 'actualSpend', 'used']),
      status: JsonHelpers.asString(json, ['status']),
      raw: json,
    );
  }
}
