import 'json_helpers.dart';

class VendorModel {
  const VendorModel({
    required this.id,
    required this.name,
    this.code = '',
    this.category = '',
    this.contactName = '',
    this.email = '',
    this.phone = '',
    this.status = '',
    this.rating = 0,
    this.paymentTerms = '',
    this.address = '',
    this.raw = const {},
  });

  final String id;
  final String name;
  final String code;
  final String category;
  final String contactName;
  final String email;
  final String phone;
  final String status;
  final double rating;
  final String paymentTerms;
  final String address;
  final Map<String, dynamic> raw;

  factory VendorModel.fromJson(Map<String, dynamic> json) {
    return VendorModel(
      id: JsonHelpers.asString(json, ['id', '_id', 'vendorId']),
      name: JsonHelpers.asString(json, ['name', 'vendorName', 'companyName']),
      code: JsonHelpers.asString(json, ['code', 'vendorCode']),
      category: JsonHelpers.asString(json, ['category', 'type']),
      contactName: JsonHelpers.asString(json, ['contactName', 'contactPerson']),
      email: JsonHelpers.asString(json, ['email', 'contactEmail']),
      phone: JsonHelpers.asString(json, ['phone', 'contactPhone']),
      status: JsonHelpers.asString(json, ['status'], fallback: 'active'),
      rating: JsonHelpers.asDouble(json, ['rating', 'score']),
      paymentTerms: JsonHelpers.asString(json, ['paymentTerms', 'terms']),
      address: JsonHelpers.asString(json, ['address']),
      raw: json,
    );
  }
}
