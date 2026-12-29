import 'json_helpers.dart';

class AssetModel {
  const AssetModel({
    required this.id,
    required this.name,
    this.assetTag = '',
    this.category = '',
    this.status = '',
    this.condition = '',
    this.location = '',
    this.department = '',
    this.custodianName = '',
    this.vendorId = '',
    this.vendorName = '',
    this.manufacturer = '',
    this.model = '',
    this.purchaseDate = '',
    this.warrantyExpiry = '',
    this.purchaseValue = 0,
    this.currentValue = 0,
    this.serialNumber = '',
    this.notes = '',
    this.raw = const {},
  });

  final String id;
  final String name;
  final String assetTag;
  final String category;
  final String status;
  final String condition;
  final String location;
  final String department;
  final String custodianName;
  final String vendorId;
  final String vendorName;
  final String manufacturer;
  final String model;
  final String purchaseDate;
  final String warrantyExpiry;
  final double purchaseValue;
  final double currentValue;
  final String serialNumber;
  final String notes;
  final Map<String, dynamic> raw;

  double get effectiveBookValue =>
      currentValue > 0 ? currentValue : purchaseValue;

  double get depreciationAmount =>
      (purchaseValue - effectiveBookValue).clamp(0.0, double.infinity);

  bool get isAssigned {
    final s = status.toLowerCase();
    return s.contains('assign') ||
        s.contains('in_use') ||
        s.contains('in use') ||
        s == 'deployed' ||
        s == 'active' && custodianName.isNotEmpty;
  }

  bool get isInMaintenance {
    final s = status.toLowerCase();
    return s.contains('maint') || s.contains('repair') || s.contains('service');
  }

  bool get isAvailable {
    final s = status.toLowerCase();
    return s.contains('avail') ||
        s.contains('stock') ||
        s.contains('unassigned') ||
        s == 'idle' ||
        (!isAssigned && !isInMaintenance && !s.contains('retir') && !s.contains('dispos'));
  }

  factory AssetModel.fromJson(Map<String, dynamic> json) {
    final purchaseVal = JsonHelpers.asDouble(
      json,
      ['purchaseValue', 'purchaseCost', 'cost', 'acquisitionCost', 'price', 'value'],
    );
    final currentVal = JsonHelpers.asDouble(
      json,
      ['currentValue', 'bookValue', 'netBookValue', 'depreciatedValue'],
      fallback: purchaseVal,
    );

    return AssetModel(
      id: JsonHelpers.asString(json, ['id', '_id', 'assetId']),
      name: JsonHelpers.asString(json, ['name', 'assetName', 'title', 'itemName']),
      assetTag: JsonHelpers.asString(json, ['assetTag', 'tag', 'code', 'assetCode']),
      category: JsonHelpers.asString(json, ['category', 'categoryName', 'type', 'assetType']),
      status: JsonHelpers.asString(json, ['status', 'state'], fallback: 'available'),
      condition: JsonHelpers.asString(json, ['condition', 'health']),
      location: JsonHelpers.asString(json, ['location', 'locationName', 'site', 'office']),
      department: JsonHelpers.asString(json, ['department', 'departmentName']),
      custodianName: JsonHelpers.asString(
        json,
        ['custodianName', 'assignedToName', 'assignedTo', 'custodian', 'employeeName'],
      ),
      vendorId: JsonHelpers.asString(json, ['vendorId', 'supplierId']),
      vendorName: JsonHelpers.asString(json, ['vendorName', 'vendor', 'supplierName']),
      manufacturer: JsonHelpers.asString(json, ['manufacturer', 'brand', 'make']),
      model: JsonHelpers.asString(json, ['model', 'modelNumber']),
      purchaseDate: JsonHelpers.asString(json, ['purchaseDate', 'acquiredDate', 'acquisitionDate', 'createdAt']),
      warrantyExpiry: JsonHelpers.asString(json, ['warrantyExpiry', 'warrantyEndDate']),
      purchaseValue: purchaseVal,
      currentValue: currentVal,
      serialNumber: JsonHelpers.asString(json, ['serialNumber', 'serial', 'serialNo']),
      notes: JsonHelpers.asString(json, ['notes', 'description', 'remarks']),
      raw: json,
    );
  }
}
