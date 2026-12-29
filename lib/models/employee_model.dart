import 'json_helpers.dart';

class EmployeeModel {
  const EmployeeModel({
    required this.id,
    required this.name,
    this.employeeCode = '',
    this.email = '',
    this.phone = '',
    this.department = '',
    this.role = '',
    this.jobTitle = '',
    this.status = 'active',
    this.joinDate = '',
    this.managerName = '',
    this.location = '',
    this.salary,
    this.raw = const {},
  });

  final String id;
  final String name;
  final String employeeCode;
  final String email;
  final String phone;
  final String department;
  final String role;
  final String jobTitle;
  final String status;
  final String joinDate;
  final String managerName;
  final String location;
  final double? salary;
  final Map<String, dynamic> raw;

  factory EmployeeModel.fromJson(Map<String, dynamic> json) {
    return EmployeeModel(
      id: JsonHelpers.asString(json, ['id', '_id', 'employeeId']),
      name: JsonHelpers.asString(json, ['name', 'fullName', 'employeeName']),
      employeeCode: JsonHelpers.asString(json, ['employeeCode', 'code', 'empCode']),
      email: JsonHelpers.asString(json, ['email']),
      phone: JsonHelpers.asString(json, ['phone', 'mobile']),
      department: JsonHelpers.asString(json, ['department', 'departmentName']),
      role: JsonHelpers.asString(json, ['role']),
      jobTitle: JsonHelpers.asString(json, ['jobTitle', 'designation', 'title', 'position']),
      status: JsonHelpers.asString(json, ['status'], fallback: 'active'),
      joinDate: JsonHelpers.asString(json, ['joinDate', 'joiningDate', 'hireDate']),
      managerName: JsonHelpers.asString(json, ['managerName', 'reportingManager']),
      location: JsonHelpers.asString(json, ['location', 'workLocation']),
      salary: JsonHelpers.asNullableDouble(json, ['salary', 'ctc', 'baseSalary']),
      raw: json,
    );
  }
}

class DepartmentModel {
  const DepartmentModel({
    required this.id,
    required this.name,
    this.code = '',
    this.headName = '',
    this.description = '',
    this.employeeCount = 0,
    this.raw = const {},
  });

  final String id;
  final String name;
  final String code;
  final String headName;
  final String description;
  final int employeeCount;
  final Map<String, dynamic> raw;

  factory DepartmentModel.fromJson(Map<String, dynamic> json) {
    return DepartmentModel(
      id: JsonHelpers.asString(json, ['id', '_id']),
      name: JsonHelpers.asString(json, ['name', 'departmentName']),
      code: JsonHelpers.asString(json, ['code']),
      headName: JsonHelpers.asString(json, ['headName', 'head', 'managerName']),
      description: JsonHelpers.asString(json, ['description']),
      employeeCount: JsonHelpers.asInt(json, ['employeeCount', 'headcount', 'membersCount']),
      raw: json,
    );
  }
}
