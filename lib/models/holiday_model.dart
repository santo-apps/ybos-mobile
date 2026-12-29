import 'json_helpers.dart';

class HolidayModel {
  const HolidayModel({
    required this.id,
    required this.name,
    this.date = '',
    this.type = '',
    this.location = '',
    this.description = '',
    this.raw = const {},
  });

  final String id;
  final String name;
  final String date;
  final String type;
  final String location;
  final String description;
  final Map<String, dynamic> raw;

  factory HolidayModel.fromJson(Map<String, dynamic> json) {
    return HolidayModel(
      id: JsonHelpers.asString(json, ['id', '_id']),
      name: JsonHelpers.asString(json, ['name', 'title', 'holidayName']),
      date: JsonHelpers.asString(json, ['date', 'holidayDate']),
      type: JsonHelpers.asString(json, ['type', 'category']),
      location: JsonHelpers.asString(json, ['location', 'region']),
      description: JsonHelpers.asString(json, ['description']),
      raw: json,
    );
  }
}
