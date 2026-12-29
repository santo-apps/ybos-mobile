import 'json_helpers.dart';

class LeadModel {
  const LeadModel({
    required this.id,
    required this.name,
    this.company = '',
    this.email = '',
    this.phone = '',
    this.stage = '',
    this.source = '',
    this.value = 0,
    this.ownerName = '',
    this.raw = const {},
  });

  final String id;
  final String name;
  final String company;
  final String email;
  final String phone;
  final String stage;
  final String source;
  final double value;
  final String ownerName;
  final Map<String, dynamic> raw;

  factory LeadModel.fromJson(Map<String, dynamic> json) {
    return LeadModel(
      id: JsonHelpers.asString(json, ['id', '_id']),
      name: JsonHelpers.asString(json, ['name', 'contactName', 'title', 'company']),
      company: JsonHelpers.asString(json, ['company', 'companyName', 'organization']),
      email: JsonHelpers.asString(json, ['email']),
      phone: JsonHelpers.asString(json, ['phone']),
      stage: JsonHelpers.asString(json, ['stage', 'status']),
      source: JsonHelpers.asString(json, ['source', 'leadSource']),
      value: JsonHelpers.asDouble(json, ['value', 'dealValue', 'estimatedValue']),
      ownerName: JsonHelpers.asString(json, ['ownerName', 'assignedTo']),
      raw: json,
    );
  }
}

class SalesQuotationModel {
  const SalesQuotationModel({
    required this.id,
    this.quoteNumber = '',
    this.customerName = '',
    this.total = 0,
    this.status = '',
    this.validUntil = '',
    this.raw = const {},
  });

  final String id;
  final String quoteNumber;
  final String customerName;
  final double total;
  final String status;
  final String validUntil;
  final Map<String, dynamic> raw;

  factory SalesQuotationModel.fromJson(Map<String, dynamic> json) {
    return SalesQuotationModel(
      id: JsonHelpers.asString(json, ['id', '_id']),
      quoteNumber: JsonHelpers.asString(json, ['quoteNumber', 'quotationNumber', 'number']),
      customerName: JsonHelpers.asString(json, ['customerName', 'clientName']),
      total: JsonHelpers.asDouble(json, ['total', 'totalAmount', 'amount']),
      status: JsonHelpers.asString(json, ['status']),
      validUntil: JsonHelpers.asString(json, ['validUntil', 'expiryDate']),
      raw: json,
    );
  }
}

class SalesOrderModel {
  const SalesOrderModel({
    required this.id,
    this.orderNumber = '',
    this.customerName = '',
    this.total = 0,
    this.status = '',
    this.orderDate = '',
    this.raw = const {},
  });

  final String id;
  final String orderNumber;
  final String customerName;
  final double total;
  final String status;
  final String orderDate;
  final Map<String, dynamic> raw;

  factory SalesOrderModel.fromJson(Map<String, dynamic> json) {
    return SalesOrderModel(
      id: JsonHelpers.asString(json, ['id', '_id']),
      orderNumber: JsonHelpers.asString(json, ['orderNumber', 'number']),
      customerName: JsonHelpers.asString(json, ['customerName', 'clientName']),
      total: JsonHelpers.asDouble(json, ['total', 'totalAmount', 'amount']),
      status: JsonHelpers.asString(json, ['status']),
      orderDate: JsonHelpers.asString(json, ['orderDate', 'date', 'createdAt']),
      raw: json,
    );
  }
}
