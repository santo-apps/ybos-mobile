import 'json_helpers.dart';

class PurchaseRequisitionModel {
  const PurchaseRequisitionModel({
    required this.id,
    this.prNumber = '',
    this.title = '',
    this.department = '',
    this.requesterName = '',
    this.estimatedAmount = 0,
    this.status = '',
    this.createdAt = '',
    this.raw = const {},
  });

  final String id;
  final String prNumber;
  final String title;
  final String department;
  final String requesterName;
  final double estimatedAmount;
  final String status;
  final String createdAt;
  final Map<String, dynamic> raw;

  factory PurchaseRequisitionModel.fromJson(Map<String, dynamic> json) {
    return PurchaseRequisitionModel(
      id: JsonHelpers.asString(json, ['id', '_id']),
      prNumber: JsonHelpers.asString(json, ['prNumber', 'number', 'code']),
      title: JsonHelpers.asString(json, ['title', 'description', 'itemSummary']),
      department: JsonHelpers.asString(json, ['department']),
      requesterName: JsonHelpers.asString(json, ['requesterName', 'requestedBy']),
      estimatedAmount: JsonHelpers.asDouble(json, ['estimatedAmount', 'totalAmount', 'amount']),
      status: JsonHelpers.asString(json, ['status']),
      createdAt: JsonHelpers.asString(json, ['createdAt', 'date']),
      raw: json,
    );
  }
}

class RfqModel {
  const RfqModel({
    required this.id,
    this.rfqNumber = '',
    this.title = '',
    this.dueDate = '',
    this.status = '',
    this.raw = const {},
  });

  final String id;
  final String rfqNumber;
  final String title;
  final String dueDate;
  final String status;
  final Map<String, dynamic> raw;

  factory RfqModel.fromJson(Map<String, dynamic> json) {
    return RfqModel(
      id: JsonHelpers.asString(json, ['id', '_id']),
      rfqNumber: JsonHelpers.asString(json, ['rfqNumber', 'number']),
      title: JsonHelpers.asString(json, ['title', 'description']),
      dueDate: JsonHelpers.asString(json, ['dueDate', 'closingDate']),
      status: JsonHelpers.asString(json, ['status']),
      raw: json,
    );
  }
}

class VendorQuotationModel {
  const VendorQuotationModel({
    required this.id,
    this.quotationNumber = '',
    this.vendorName = '',
    this.total = 0,
    this.status = '',
    this.raw = const {},
  });

  final String id;
  final String quotationNumber;
  final String vendorName;
  final double total;
  final String status;
  final Map<String, dynamic> raw;

  factory VendorQuotationModel.fromJson(Map<String, dynamic> json) {
    return VendorQuotationModel(
      id: JsonHelpers.asString(json, ['id', '_id']),
      quotationNumber: JsonHelpers.asString(json, ['quotationNumber', 'quoteNumber', 'number']),
      vendorName: JsonHelpers.asString(json, ['vendorName', 'vendor']),
      total: JsonHelpers.asDouble(json, ['total', 'totalAmount', 'amount']),
      status: JsonHelpers.asString(json, ['status']),
      raw: json,
    );
  }
}

class PurchaseOrderModel {
  const PurchaseOrderModel({
    required this.id,
    this.poNumber = '',
    this.vendorId = '',
    this.vendorName = '',
    this.total = 0,
    this.status = '',
    this.orderDate = '',
    this.raw = const {},
  });

  final String id;
  final String poNumber;
  final String vendorId;
  final String vendorName;
  final double total;
  final String status;
  final String orderDate;
  final Map<String, dynamic> raw;

  factory PurchaseOrderModel.fromJson(Map<String, dynamic> json) {
    return PurchaseOrderModel(
      id: JsonHelpers.asString(json, ['id', '_id']),
      poNumber: JsonHelpers.asString(json, ['poNumber', 'number']),
      vendorId: JsonHelpers.asString(json, ['vendorId']),
      vendorName: JsonHelpers.asString(json, ['vendorName', 'vendor']),
      total: JsonHelpers.asDouble(json, ['total', 'totalAmount', 'amount']),
      status: JsonHelpers.asString(json, ['status']),
      orderDate: JsonHelpers.asString(json, ['orderDate', 'date', 'createdAt']),
      raw: json,
    );
  }
}

class GrnModel {
  const GrnModel({
    required this.id,
    this.grnNumber = '',
    this.poNumber = '',
    this.vendorName = '',
    this.receivedDate = '',
    this.status = '',
    this.raw = const {},
  });

  final String id;
  final String grnNumber;
  final String poNumber;
  final String vendorName;
  final String receivedDate;
  final String status;
  final Map<String, dynamic> raw;

  factory GrnModel.fromJson(Map<String, dynamic> json) {
    return GrnModel(
      id: JsonHelpers.asString(json, ['id', '_id']),
      grnNumber: JsonHelpers.asString(json, ['grnNumber', 'number']),
      poNumber: JsonHelpers.asString(json, ['poNumber', 'purchaseOrderNumber']),
      vendorName: JsonHelpers.asString(json, ['vendorName', 'vendor']),
      receivedDate: JsonHelpers.asString(json, ['receivedDate', 'date', 'createdAt']),
      status: JsonHelpers.asString(json, ['status']),
      raw: json,
    );
  }
}
