import '../core/network/api_client.dart';
import '../models/attendance_model.dart';
import '../models/employee_model.dart';
import '../models/exit_request_model.dart';
import '../models/holiday_model.dart';
import '../models/leave_request_model.dart';
import '../models/payslip_model.dart';
import '../models/shift_model.dart';
import '../models/wfh_request_model.dart';
import 'base_provider.dart';

enum EmployeeSortField {
  nameAsc,
  nameDesc,
  departmentAsc,
  joinDateNewest,
  statusAsc,
}

enum LeaveSortField {
  startDateNewest,
  startDateOldest,
  daysHighToLow,
  statusAsc,
}

class HrmsProvider extends BaseDomainProvider {
  HrmsProvider(super.apiClient);

  List<EmployeeModel> _employees = const [];
  List<DepartmentModel> _departments = const [];
  List<AttendanceModel> _attendance = const [];
  List<ShiftModel> _shifts = const [];
  List<WfhRequestModel> _wfhRequests = const [];
  List<LeaveRequestModel> _leaves = const [];
  List<HolidayModel> _holidays = const [];
  List<PayrollModel> _payrolls = const [];
  List<PayslipModel> _payslips = const [];
  Map<String, dynamic> _payslipSettings = const {};
  List<Map<String, dynamic>> _documents = const [];
  List<Map<String, dynamic>> _trainings = const [];
  List<Map<String, dynamic>> _onboardingTasks = const [];
  List<Map<String, dynamic>> _reviews = const [];
  List<ExitRequestModel> _exits = const [];

  List<EmployeeModel> get employees => _employees;
  List<DepartmentModel> get departments => _departments;
  List<AttendanceModel> get attendance => _attendance;
  List<ShiftModel> get shifts => _shifts;
  List<WfhRequestModel> get wfhRequests => _wfhRequests;
  List<LeaveRequestModel> get leaves => _leaves;
  List<HolidayModel> get holidays => _holidays;
  List<PayrollModel> get payrolls => _payrolls;
  List<PayslipModel> get payslips => _payslips;
  Map<String, dynamic> get payslipSettings => _payslipSettings;
  List<Map<String, dynamic>> get documents => _documents;
  List<Map<String, dynamic>> get trainings => _trainings;
  List<Map<String, dynamic>> get onboardingTasks => _onboardingTasks;
  List<Map<String, dynamic>> get reviews => _reviews;
  List<ExitRequestModel> get exits => _exits;

  // --- Computed Live Summary Metrics (strictly from real API records) ---
  int get activeEmployeesCount => _employees
      .where((e) => !e.status.toLowerCase().contains('inactive') && !e.status.toLowerCase().contains('terminat'))
      .length;
  int get pendingLeavesCount => _leaves.where((l) => l.isPending).length;
  int get approvedLeavesCount => _leaves
      .where((l) => !l.isPending && l.approvalStatus.toLowerCase().contains('approv'))
      .length;
  int get rejectedLeavesCount => _leaves
      .where((l) => !l.isPending && l.approvalStatus.toLowerCase().contains('reject'))
      .length;
  int get pendingWfhCount => _wfhRequests.where((w) => w.isPending).length;

  double get totalPayrollGross =>
      _payrolls.fold<double>(0, (sum, p) => sum + p.totalGross);
  double get totalPayrollDeductions =>
      _payrolls.fold<double>(0, (sum, p) => sum + p.totalDeductions);
  double get totalPayrollNet =>
      _payrolls.fold<double>(0, (sum, p) => sum + p.totalNet);
  double get totalPayslipsNet =>
      _payslips.fold<double>(0, (sum, p) => sum + p.netPay);

  List<String> get uniqueEmployeeDepartments {
    final set = <String>{};
    for (final e in _employees) {
      if (e.department.trim().isNotEmpty) set.add(e.department.trim());
    }
    for (final d in _departments) {
      if (d.name.trim().isNotEmpty) set.add(d.name.trim());
    }
    final list = set.toList()..sort();
    return list;
  }

  List<String> get uniqueEmployeeStatuses {
    final set = <String>{};
    for (final e in _employees) {
      if (e.status.trim().isNotEmpty) set.add(e.status.trim());
    }
    final list = set.toList()..sort();
    return list;
  }

  List<String> get uniqueEmployeeLocations {
    final set = <String>{};
    for (final e in _employees) {
      if (e.location.trim().isNotEmpty) set.add(e.location.trim());
    }
    final list = set.toList()..sort();
    return list;
  }

  List<EmployeeModel> filterAndSortEmployees({
    String query = '',
    String? departmentFilter,
    String? statusFilter,
    String? locationFilter,
    EmployeeSortField sortBy = EmployeeSortField.nameAsc,
  }) {
    final q = query.trim().toLowerCase();
    final filtered = _employees.where((e) {
      if (departmentFilter != null &&
          departmentFilter.isNotEmpty &&
          e.department.toLowerCase() != departmentFilter.toLowerCase()) {
        return false;
      }
      if (statusFilter != null &&
          statusFilter.isNotEmpty &&
          e.status.toLowerCase() != statusFilter.toLowerCase()) {
        return false;
      }
      if (locationFilter != null &&
          locationFilter.isNotEmpty &&
          e.location.toLowerCase() != locationFilter.toLowerCase()) {
        return false;
      }
      if (q.isNotEmpty) {
        final haystack = [
          e.name,
          e.employeeCode,
          e.email,
          e.phone,
          e.department,
          e.jobTitle,
          e.role,
          e.location,
          e.managerName,
          e.status,
        ].join(' ').toLowerCase();
        if (!haystack.contains(q)) return false;
      }
      return true;
    }).toList();

    filtered.sort((a, b) {
      return switch (sortBy) {
        EmployeeSortField.nameAsc =>
          a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        EmployeeSortField.nameDesc =>
          b.name.toLowerCase().compareTo(a.name.toLowerCase()),
        EmployeeSortField.departmentAsc =>
          a.department.toLowerCase().compareTo(b.department.toLowerCase()),
        EmployeeSortField.joinDateNewest => b.joinDate.compareTo(a.joinDate),
        EmployeeSortField.statusAsc =>
          a.status.toLowerCase().compareTo(b.status.toLowerCase()),
      };
    });
    return filtered;
  }

  List<LeaveRequestModel> filterAndSortLeaves({
    String query = '',
    String statusFilter = 'all', // all | pending | approved | rejected
    LeaveSortField sortBy = LeaveSortField.startDateNewest,
  }) {
    final q = query.trim().toLowerCase();
    final sf = statusFilter.toLowerCase();
    final filtered = _leaves.where((l) {
      if (sf == 'pending' && !l.isPending) return false;
      if (sf == 'approved' &&
          (l.isPending || !l.approvalStatus.toLowerCase().contains('approv'))) {
        return false;
      }
      if (sf == 'rejected' &&
          (l.isPending || !l.approvalStatus.toLowerCase().contains('reject'))) {
        return false;
      }
      if (q.isNotEmpty) {
        final haystack = [
          l.employeeName,
          l.leaveType,
          l.reason,
          l.startDate,
          l.endDate,
          l.approvalStatus,
        ].join(' ').toLowerCase();
        if (!haystack.contains(q)) return false;
      }
      return true;
    }).toList();

    filtered.sort((a, b) {
      return switch (sortBy) {
        LeaveSortField.startDateNewest => b.startDate.compareTo(a.startDate),
        LeaveSortField.startDateOldest => a.startDate.compareTo(b.startDate),
        LeaveSortField.daysHighToLow => b.days.compareTo(a.days),
        LeaveSortField.statusAsc =>
          a.approvalStatus.toLowerCase().compareTo(b.approvalStatus.toLowerCase()),
      };
    });
    return filtered;
  }

  @override
  void resetState() {
    _employees = const [];
    _departments = const [];
    _attendance = const [];
    _shifts = const [];
    _wfhRequests = const [];
    _leaves = const [];
    _holidays = const [];
    _payrolls = const [];
    _payslips = const [];
    _payslipSettings = const {};
    _documents = const [];
    _trainings = const [];
    _onboardingTasks = const [];
    _reviews = const [];
    _exits = const [];
  }

  // --- Employees ---
  Future<void> fetchEmployees() async {
    await runSafe(() async {
      final res = await apiClient.get('/api/hr/employees');
      _employees = ApiClient.extractList(res, preferredKeys: ['employees'])
          .map(EmployeeModel.fromJson)
          .toList();
    });
  }

  Future<bool> createEmployee(Map<String, dynamic> payload) async {
    final result = await runSafe(() async {
      await apiClient.post('/api/hr/employees', body: payload);
      await fetchEmployees();
      return true;
    });
    return result ?? false;
  }

  Future<bool> updateEmployee(String id, Map<String, dynamic> payload) async {
    final result = await runSafe(() async {
      await apiClient.put('/api/hr/employees/$id', body: payload);
      await fetchEmployees();
      return true;
    });
    return result ?? false;
  }

  Future<bool> deleteEmployee(String id) async {
    final result = await runSafe(() async {
      await apiClient.delete('/api/hr/employees/$id');
      await fetchEmployees();
      return true;
    });
    return result ?? false;
  }

  // --- Departments ---
  Future<void> fetchDepartments() async {
    await runSafe(() async {
      final res = await apiClient.get('/api/hr/departments');
      _departments = ApiClient.extractList(res, preferredKeys: ['departments'])
          .map(DepartmentModel.fromJson)
          .toList();
    });
  }

  Future<bool> createDepartment(Map<String, dynamic> payload) async {
    final result = await runSafe(() async {
      await apiClient.post('/api/hr/departments', body: payload);
      await fetchDepartments();
      return true;
    });
    return result ?? false;
  }

  Future<bool> updateDepartment(String id, Map<String, dynamic> payload) async {
    final result = await runSafe(() async {
      await apiClient.put('/api/hr/departments/$id', body: payload);
      await fetchDepartments();
      return true;
    });
    return result ?? false;
  }

  Future<bool> deleteDepartment(String id) async {
    final result = await runSafe(() async {
      await apiClient.delete('/api/hr/departments/$id');
      await fetchDepartments();
      return true;
    });
    return result ?? false;
  }

  // --- Attendance & Shifts ---
  Future<void> fetchAttendance() async {
    await runSafe(() async {
      final res = await apiClient.get('/api/hrms/attendance');
      _attendance = ApiClient.extractList(res, preferredKeys: ['attendance', 'logs'])
          .map(AttendanceModel.fromJson)
          .toList();
    });
  }

  Future<bool> clockAction({
    required String action, // clock_in | clock_out
    String? location,
    String? employeeId,
    String? employeeName,
  }) async {
    final result = await runSafe(() async {
      await apiClient.post(
        '/api/hrms/attendance/clock',
        body: {
          'action': action,
          if (location != null && location.trim().isNotEmpty) 'location': location.trim(),
          if (employeeId != null && employeeId.isNotEmpty) 'employeeId': employeeId,
          if (employeeName != null && employeeName.isNotEmpty) 'employeeName': employeeName,
        },
      );
      await fetchAttendance();
      return true;
    });
    return result ?? false;
  }

  Future<bool> createAttendanceLog(Map<String, dynamic> payload) async {
    final result = await runSafe(() async {
      await apiClient.post('/api/hrms/attendance', body: payload);
      await fetchAttendance();
      return true;
    });
    return result ?? false;
  }

  Future<bool> deleteAttendanceLog(String id) async {
    final result = await runSafe(() async {
      await apiClient.delete('/api/hrms/attendance/$id');
      await fetchAttendance();
      return true;
    });
    return result ?? false;
  }

  Future<void> fetchShifts() async {
    await runSafe(() async {
      final res = await apiClient.get('/api/hrms/shifts');
      _shifts = ApiClient.extractList(res, preferredKeys: ['shifts'])
          .map(ShiftModel.fromJson)
          .toList();
    });
  }

  Future<bool> createShift(Map<String, dynamic> payload) async {
    final result = await runSafe(() async {
      await apiClient.post('/api/hrms/shifts', body: payload);
      await fetchShifts();
      return true;
    });
    return result ?? false;
  }

  Future<bool> deleteShift(String id) async {
    final result = await runSafe(() async {
      await apiClient.delete('/api/hrms/shifts/$id');
      await fetchShifts();
      return true;
    });
    return result ?? false;
  }

  // --- WFH Requests ---
  Future<void> fetchWfhRequests() async {
    await runSafe(() async {
      final res = await apiClient.get('/api/hrms/wfh');
      _wfhRequests = ApiClient.extractList(res, preferredKeys: ['wfh', 'requests'])
          .map(WfhRequestModel.fromJson)
          .toList();
    });
  }

  Future<bool> submitWfhRequest({
    required String date,
    required String reason,
  }) async {
    final result = await runSafe(() async {
      await apiClient.post(
        '/api/hrms/wfh',
        body: {'date': date, 'reason': reason.trim()},
      );
      await fetchWfhRequests();
      return true;
    });
    return result ?? false;
  }

  Future<bool> approveWfhRequest(String id, {required String status}) async {
    if (auth?.canApproveHrRequests != true) {
      setError(ForbiddenException(message: 'Access Restricted: Only HR or Top Management can approve WFH requests.'));
      return false;
    }
    final result = await runSafe(() async {
      await apiClient.put(
        '/api/hrms/wfh/$id/approve',
        body: {'status': status, 'approvalStatus': status},
      );
      await fetchWfhRequests();
      return true;
    });
    return result ?? false;
  }

  Future<bool> deleteWfhRequest(String id) async {
    final result = await runSafe(() async {
      await apiClient.delete('/api/hrms/wfh/$id');
      await fetchWfhRequests();
      return true;
    });
    return result ?? false;
  }

  // --- Leaves (NO leave balance/quota tracking) ---
  Future<void> fetchLeaves() async {
    await runSafe(() async {
      final res = await apiClient.get('/api/hr/leaves');
      _leaves = ApiClient.extractList(res, preferredKeys: ['leaves'])
          .map(LeaveRequestModel.fromJson)
          .toList();
    });
  }

  Future<bool> submitLeaveRequest({
    required String leaveType,
    required String startDate,
    required String endDate,
    required double days,
    required String reason,
  }) async {
    final result = await runSafe(() async {
      await apiClient.post(
        '/api/hr/leaves',
        body: {
          'leaveType': leaveType,
          'startDate': startDate,
          'endDate': endDate,
          'days': days,
          'reason': reason.trim(),
        },
      );
      await fetchLeaves();
      return true;
    });
    return result ?? false;
  }

  Future<bool> updateLeaveApproval(String id, {required String approvalStatus}) async {
    if (auth?.canApproveHrRequests != true) {
      setError(ForbiddenException(message: 'Access Restricted: Only HR or Top Management can approve leaves.'));
      return false;
    }
    final result = await runSafe(() async {
      await apiClient.put(
        '/api/hr/leaves/$id',
        body: {'approvalStatus': approvalStatus, 'status': approvalStatus},
      );
      await fetchLeaves();
      return true;
    });
    return result ?? false;
  }

  Future<bool> deleteLeaveRequest(String id) async {
    final result = await runSafe(() async {
      await apiClient.delete('/api/hr/leaves/$id');
      await fetchLeaves();
      return true;
    });
    return result ?? false;
  }

  // --- Holidays ---
  Future<void> fetchHolidays() async {
    await runSafe(() async {
      final res = await apiClient.get('/api/hrms/holidays');
      _holidays = ApiClient.extractList(res, preferredKeys: ['holidays'])
          .map(HolidayModel.fromJson)
          .toList();
    });
  }

  Future<bool> createHoliday(Map<String, dynamic> payload) async {
    final result = await runSafe(() async {
      await apiClient.post('/api/hrms/holidays', body: payload);
      await fetchHolidays();
      return true;
    });
    return result ?? false;
  }

  Future<bool> deleteHoliday(String id) async {
    final result = await runSafe(() async {
      await apiClient.delete('/api/hrms/holidays/$id');
      await fetchHolidays();
      return true;
    });
    return result ?? false;
  }

  // --- Payroll & Payslips ---
  Future<void> fetchPayrolls() async {
    if (auth?.canViewPayroll != true) {
      setError(ForbiddenException(message: 'Access Restricted: Payroll is restricted to HR, Finance, and Top Management.'));
      return;
    }
    await runSafe(() async {
      final res = await apiClient.get('/api/hr/payrolls');
      _payrolls = ApiClient.extractList(res, preferredKeys: ['payrolls'])
          .map(PayrollModel.fromJson)
          .toList();
    });
  }

  Future<bool> createPayroll(Map<String, dynamic> payload) async {
    final result = await runSafe(() async {
      await apiClient.post('/api/hr/payrolls', body: payload);
      await fetchPayrolls();
      return true;
    });
    return result ?? false;
  }

  Future<void> fetchPayslips() async {
    await runSafe(() async {
      final res = await apiClient.get('/api/hr/payslips');
      _payslips = ApiClient.extractList(res, preferredKeys: ['payslips'])
          .map(PayslipModel.fromJson)
          .toList();
    });
  }

  Future<bool> generatePayslips(Map<String, dynamic> payload) async {
    final result = await runSafe(() async {
      await apiClient.post('/api/hr/payslips/generate', body: payload);
      await fetchPayslips();
      return true;
    });
    return result ?? false;
  }

  Future<void> fetchPayslipSettings() async {
    await runSafe(() async {
      final res = await apiClient.get('/api/hr/payslips/settings');
      _payslipSettings = ApiClient.extractMap(res, preferredKeys: ['settings']);
    });
  }

  // --- Documents, Trainings, Onboarding, Reviews, Exits ---
  Future<void> fetchDocuments() async {
    await runSafe(() async {
      final res = await apiClient.get('/api/hrms/documents');
      _documents = ApiClient.extractList(res, preferredKeys: ['documents']);
    });
  }

  Future<bool> createDocument(Map<String, dynamic> payload) async {
    final result = await runSafe(() async {
      await apiClient.post('/api/hrms/documents', body: payload);
      await fetchDocuments();
      return true;
    });
    return result ?? false;
  }

  Future<void> fetchTrainings() async {
    await runSafe(() async {
      final res = await apiClient.get('/api/hrms/trainings');
      _trainings = ApiClient.extractList(res, preferredKeys: ['trainings']);
    });
  }

  Future<bool> createTraining(Map<String, dynamic> payload) async {
    final result = await runSafe(() async {
      await apiClient.post('/api/hrms/trainings', body: payload);
      await fetchTrainings();
      return true;
    });
    return result ?? false;
  }

  Future<void> fetchOnboarding() async {
    await runSafe(() async {
      final res = await apiClient.get('/api/hrms/onboarding');
      _onboardingTasks = ApiClient.extractList(res, preferredKeys: ['onboarding', 'tasks']);
    });
  }

  Future<bool> toggleOnboardingTask(String id) async {
    final result = await runSafe(() async {
      await apiClient.put('/api/hrms/onboarding/$id/toggle');
      await fetchOnboarding();
      return true;
    });
    return result ?? false;
  }

  Future<void> fetchReviews() async {
    await runSafe(() async {
      final res = await apiClient.get('/api/hrms/reviews');
      _reviews = ApiClient.extractList(res, preferredKeys: ['reviews']);
    });
  }

  Future<bool> createReview(Map<String, dynamic> payload) async {
    final result = await runSafe(() async {
      await apiClient.post('/api/hrms/reviews', body: payload);
      await fetchReviews();
      return true;
    });
    return result ?? false;
  }

  Future<void> fetchExits() async {
    await runSafe(() async {
      final res = await apiClient.get('/api/hrms/exits');
      _exits = ApiClient.extractList(res, preferredKeys: ['exits'])
          .map(ExitRequestModel.fromJson)
          .toList();
    });
  }

  Future<bool> submitExitRequest({
    required String lastWorkingDate,
    required String reason,
  }) async {
    final result = await runSafe(() async {
      await apiClient.post(
        '/api/hrms/exits',
        body: {
          'lastWorkingDate': lastWorkingDate,
          'reason': reason.trim(),
        },
      );
      await fetchExits();
      return true;
    });
    return result ?? false;
  }

  Future<bool> updateExitRequest(String id, Map<String, dynamic> payload) async {
    final result = await runSafe(() async {
      await apiClient.put('/api/hrms/exits/$id', body: payload);
      await fetchExits();
      return true;
    });
    return result ?? false;
  }
}
