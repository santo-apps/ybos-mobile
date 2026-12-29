import 'json_helpers.dart';

class UserModel {
  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.jobTitle = '',
    this.department = '',
    this.employeeId,
    this.avatarUrl,
    this.status = 'active',
    this.phone,
    this.raw = const {},
  });

  final String id;
  final String name;
  final String email;
  final String role;
  final String jobTitle;
  final String department;
  final String? employeeId;
  final String? avatarUrl;
  final String status;
  final String? phone;
  final Map<String, dynamic> raw;

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: JsonHelpers.asString(json, ['id', '_id', 'userId']),
      name: JsonHelpers.asString(json, ['name', 'fullName', 'displayName', 'email']),
      email: JsonHelpers.asString(json, ['email']),
      role: JsonHelpers.asString(json, ['role', 'roleName'], fallback: 'Employee'),
      jobTitle: JsonHelpers.asString(json, ['jobTitle', 'title', 'designation', 'position']),
      department: JsonHelpers.asString(json, ['department', 'departmentName']),
      employeeId: JsonHelpers.asNullableString(json, ['employeeId', 'empId']),
      avatarUrl: JsonHelpers.asNullableString(json, ['avatarUrl', 'avatar', 'photoUrl']),
      status: JsonHelpers.asString(json, ['status'], fallback: 'active'),
      phone: JsonHelpers.asNullableString(json, ['phone', 'mobile']),
      raw: json,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      ...raw,
      'id': id,
      'name': name,
      'email': email,
      'role': role,
      'jobTitle': jobTitle,
      'department': department,
      if (employeeId != null) 'employeeId': employeeId,
      if (avatarUrl != null) 'avatarUrl': avatarUrl,
      'status': status,
      if (phone != null) 'phone': phone,
    };
  }
}

class SessionInfo {
  const SessionInfo({
    required this.id,
    this.createdAt,
    this.expiresAt,
    this.userAgent,
    this.ipAddress,
    this.isCurrent = false,
  });

  final String id;
  final String? createdAt;
  final String? expiresAt;
  final String? userAgent;
  final String? ipAddress;
  final bool isCurrent;

  factory SessionInfo.fromJson(Map<String, dynamic> json) {
    return SessionInfo(
      id: JsonHelpers.asString(json, ['id', 'sessionId', '_id']),
      createdAt: JsonHelpers.asNullableString(json, ['createdAt', 'created_at']),
      expiresAt: JsonHelpers.asNullableString(json, ['expiresAt', 'expires_at']),
      userAgent: JsonHelpers.asNullableString(json, ['userAgent', 'device']),
      ipAddress: JsonHelpers.asNullableString(json, ['ipAddress', 'ip']),
      isCurrent: JsonHelpers.asBool(json, ['isCurrent', 'current']),
    );
  }
}
