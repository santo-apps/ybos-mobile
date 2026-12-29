import '../../models/rbac_matrix_model.dart';
import '../../models/user_model.dart';

class RbacPolicy {
  const RbacPolicy._();

  // Canonical role names
  static const String roleOwner = 'Owner';
  static const String roleExecutiveAdmin = 'Executive Admin';
  static const String roleSystemAdmin = 'System Admin';
  static const String roleExecutiveLeadership = 'Executive Leadership';
  static const String roleHrManager = 'HR Manager';
  static const String roleFinanceOfficer = 'Finance Officer';
  static const String roleAccountant = 'Accountant';
  static const String roleSalesDirector = 'Sales Director';
  static const String roleProjectLead = 'Project Lead';
  static const String roleEmployee = 'Employee';

  // Module IDs
  static const String modOverview = 'overview';
  static const String modHr = 'hr';
  static const String modCrm = 'crm';
  static const String modCustomers = 'customers';
  static const String modProjects = 'projects';
  static const String modFinance = 'finance';
  static const String modAssets = 'assets';
  static const String modSales = 'sales';
  static const String modProcurement = 'procurement';
  static const String modVendors = 'vendors';
  static const String modConfig = 'config';
  static const String modReports = 'reports';
  static const String modAi = 'ai';
  static const String modSettings = 'settings';

  // HR Sub-tab IDs
  static const String hrTabOverview = 'overview';
  static const String hrTabEmployees = 'employees';
  static const String hrTabDepartments = 'departments';
  static const String hrTabAttendanceShifts = 'attendance_shifts';
  static const String hrTabLeaves = 'leaves';
  static const String hrTabHolidays = 'holidays';
  static const String hrTabPayroll = 'payroll';
  static const String hrTabPayslips = 'payslips';
  static const String hrTabReimbursements = 'reimbursements';
  static const String hrTabDocuments = 'documents';
  static const String hrTabTrainings = 'trainings';
  static const String hrTabOnboarding = 'onboarding';
  static const String hrTabReviews = 'reviews';
  static const String hrTabExits = 'exits';
  static const String hrTabEss = 'ess';

  static const List<String> allHrTabs = [
    hrTabOverview,
    hrTabEmployees,
    hrTabDepartments,
    hrTabAttendanceShifts,
    hrTabLeaves,
    hrTabHolidays,
    hrTabPayroll,
    hrTabPayslips,
    hrTabReimbursements,
    hrTabDocuments,
    hrTabTrainings,
    hrTabOnboarding,
    hrTabReviews,
    hrTabExits,
    hrTabEss,
  ];

  static const List<String> accountingHrTabs = [
    hrTabOverview,
    hrTabEmployees,
    hrTabPayroll,
    hrTabPayslips,
    hrTabReimbursements,
    hrTabEss,
    hrTabLeaves,
    hrTabHolidays,
    hrTabAttendanceShifts,
  ];

  static const List<String> employeeHrTabs = [
    hrTabAttendanceShifts,
    hrTabLeaves,
    hrTabHolidays,
    hrTabPayslips,
    hrTabReimbursements,
    hrTabEss,
  ];

  static const Map<String, List<String>> defaultRoleModules = {
    roleOwner: [
      modOverview,
      modHr,
      modCrm,
      modProjects,
      modFinance,
      modAssets,
      modSales,
      modProcurement,
      modConfig,
      modReports,
      modAi,
      modSettings,
    ],
    roleExecutiveAdmin: [
      modOverview,
      modHr,
      modCrm,
      modProjects,
      modFinance,
      modAssets,
      modSales,
      modProcurement,
      modConfig,
      modReports,
      modAi,
      modSettings,
    ],
    roleSystemAdmin: [
      modOverview,
      modHr,
      modCrm,
      modProjects,
      modFinance,
      modAssets,
      modSales,
      modProcurement,
      modConfig,
      modReports,
      modAi,
      modSettings,
    ],
    roleExecutiveLeadership: [
      modOverview,
      modHr,
      modCrm,
      modCustomers,
      modProjects,
      modFinance,
      modAssets,
      modSales,
      modProcurement,
      modVendors,
      modReports,
      modAi,
    ],
    roleHrManager: [
      modOverview,
      modHr,
      modProjects,
      modConfig,
      modReports,
      modAi,
    ],
    roleFinanceOfficer: [
      modOverview,
      modFinance,
      modCustomers,
      modVendors,
      modAssets,
      modSales,
      modProcurement,
      modReports,
      modAi,
    ],
    roleAccountant: [
      modOverview,
      modFinance,
      modCustomers,
      modVendors,
      modProcurement,
      modReports,
      modAi,
    ],
    roleSalesDirector: [
      modOverview,
      modCrm,
      modCustomers,
      modSales,
      modReports,
      modAi,
    ],
    roleProjectLead: [
      modOverview,
      modProjects,
      modCustomers,
      modAssets,
      modReports,
      modAi,
    ],
    roleEmployee: [
      modHr,
      modProjects,
      modAi,
    ],
  };

  /// Mapping between internal module IDs and RBAC matrix module labels.
  static const Map<String, List<String>> moduleMatrixLabels = {
    modOverview: ['Executive Overview', 'Overview', 'Dashboard'],
    modHr: ['Human Resources', 'HR', 'HRMS', 'HR & Payroll'],
    modCrm: ['CRM & Deals', 'CRM', 'Leads'],
    modCustomers: ['Customers', 'CRM & Deals', 'CRM'],
    modProjects: ['Projects & Tasks', 'Projects', 'Project Management'],
    modFinance: ['Finance & Ledger', 'Finance', 'Accounting'],
    modAssets: ['Assets & Equipment', 'Assets', 'Asset Management'],
    modSales: ['Sales & Subscriptions', 'Sales', 'Sales & Billing'],
    modProcurement: ['Procurement', 'Purchasing'],
    modVendors: ['Vendors', 'Procurement'],
    modConfig: ['Master Configurations', 'Config', 'Master Configs', 'Configuration'],
    modReports: ['Reports & Analytics', 'Reports', 'Analytics'],
    modAi: ['AI Operating Copilot', 'AI Copilot', 'AI', 'Copilot'],
    modSettings: ['User Management & RBAC', 'Settings', 'System Settings', 'Admin'],
  };

  static final RegExp _topMgmtTitleRegex = RegExp(
    r'\b(ceo|cfo|cto|cmo|coo|cro|ciso|cpo|cxo|founder|co-founder|chairman|chairperson|managing\s+director|executive\s+director|vice\s+president|vp|president|director)\b',
    caseSensitive: false,
  );

  static final RegExp _accountingRegex = RegExp(
    r'\b(finance\s+officer|accountant|accounts?\s+manager|accounts?\s+officer|finance\s+manager|controller|treasurer|cfo|chief\s+financial\s+officer)\b',
    caseSensitive: false,
  );

  static final RegExp _hrRegex = RegExp(
    r'\b(hr\s+manager|hr\s+officer|hr\s+executive|hr\s+director|head\s+of\s+hr|people\s+ops|human\s+resources?\s+(manager|director|officer|lead|head))\b',
    caseSensitive: false,
  );

  static final RegExp _salesRegex = RegExp(
    r'\b(sales\s+director|head\s+of\s+sales|vp\s+sales)\b',
    caseSensitive: false,
  );

  static final RegExp _projectRegex = RegExp(
    r'\b(project\s+lead|project\s+manager|program\s+manager|delivery\s+lead|scrum\s+master)\b',
    caseSensitive: false,
  );

  static String _norm(String? value) =>
      (value ?? '').trim().toLowerCase().replaceAll(RegExp(r'[_-]+'), ' ').replaceAll(RegExp(r'\s+'), ' ');

  /// Resolves a user's canonical role name from their explicit role and job title.
  static String resolveCanonicalRole(UserModel? user) {
    if (user == null) return roleEmployee;
    final role = _norm(user.role);
    final title = _norm(user.jobTitle);

    // 1. Exact canonical role matches first
    if (role == 'owner') return roleOwner;
    if (role == 'executive admin' ||
        role == 'admin' ||
        role == 'administrator' ||
        role == 'super admin') {
      return roleExecutiveAdmin;
    }
    if (role == 'system admin' || role == 'sysadmin') return roleSystemAdmin;
    if (role == 'executive leadership' || role == 'executive') {
      return roleExecutiveLeadership;
    }
    if (role == 'hr manager' || _hrRegex.hasMatch(role)) return roleHrManager;
    if (role == 'finance officer') return roleFinanceOfficer;
    if (role == 'accountant') return roleAccountant;
    if (role == 'sales director' || _salesRegex.hasMatch(role)) {
      return roleSalesDirector;
    }
    if (role == 'project lead' || _projectRegex.hasMatch(role)) {
      return roleProjectLead;
    }

    // 2. Check non-canonical role strings against accounting / top-mgmt patterns
    if (_accountingRegex.hasMatch(role)) return roleFinanceOfficer;
    if (_matchesTopManagementTitle(role)) return roleExecutiveLeadership;

    // 3. If role is empty or 'employee', inspect jobTitle for role elevation
    if (title.isNotEmpty) {
      if (_hrRegex.hasMatch(title)) return roleHrManager;
      if (_salesRegex.hasMatch(title)) return roleSalesDirector;
      if (RegExp(r'\bcfo\b', caseSensitive: false).hasMatch(title)) {
        return roleExecutiveLeadership;
      }
      if (_accountingRegex.hasMatch(title)) return roleFinanceOfficer;
      if (_projectRegex.hasMatch(title)) return roleProjectLead;
      if (_matchesTopManagementTitle(title)) return roleExecutiveLeadership;
    }

    return roleEmployee;
  }

  static bool _matchesTopManagementTitle(String text) {
    if (text.isEmpty) return false;
    // Exclude Sales Director and HR Director from generic "director" match
    if (_salesRegex.hasMatch(text) || _hrRegex.hasMatch(text)) {
      return false;
    }
    return _topMgmtTitleRegex.hasMatch(text);
  }

  static bool isTopManagement(UserModel? user) {
    if (user == null) return false;
    final canonical = resolveCanonicalRole(user);
    if (canonical == roleOwner ||
        canonical == roleExecutiveAdmin ||
        canonical == roleSystemAdmin ||
        canonical == roleExecutiveLeadership) {
      return true;
    }
    // Also check if explicit jobTitle carries executive title while role wasn't HR/Sales/Accounting
    final title = _norm(user.jobTitle);
    if (canonical == roleEmployee && _matchesTopManagementTitle(title)) {
      return true;
    }
    if (RegExp(r'\bcfo\b', caseSensitive: false).hasMatch(title) ||
        RegExp(r'\bcfo\b', caseSensitive: false).hasMatch(_norm(user.role))) {
      return true;
    }
    return false;
  }

  static bool isAdmin(UserModel? user) {
    if (user == null) return false;
    final canonical = resolveCanonicalRole(user);
    return canonical == roleOwner ||
        canonical == roleExecutiveAdmin ||
        canonical == roleSystemAdmin;
  }

  static bool isAccountingRole(UserModel? user) {
    if (user == null) return false;
    final canonical = resolveCanonicalRole(user);
    if (canonical == roleFinanceOfficer || canonical == roleAccountant) {
      return true;
    }
    final combined = '${_norm(user.role)} ${_norm(user.jobTitle)}';
    return _accountingRegex.hasMatch(combined);
  }

  static bool isHrRole(UserModel? user) {
    if (user == null) return false;
    final canonical = resolveCanonicalRole(user);
    if (canonical == roleHrManager) return true;
    final combined = '${_norm(user.role)} ${_norm(user.jobTitle)}';
    return _hrRegex.hasMatch(combined);
  }

  static bool isSalesRole(UserModel? user) {
    if (user == null) return false;
    return resolveCanonicalRole(user) == roleSalesDirector;
  }

  static bool isProjectLeadRole(UserModel? user) {
    if (user == null) return false;
    return resolveCanonicalRole(user) == roleProjectLead;
  }

  static bool isRegularEmployee(UserModel? user) {
    if (user == null) return true;
    return resolveCanonicalRole(user) == roleEmployee &&
        !isTopManagement(user) &&
        !isAccountingRole(user) &&
        !isHrRole(user) &&
        !isSalesRole(user) &&
        !isProjectLeadRole(user);
  }

  static List<String> allowedModules(
    UserModel? user, {
    RbacMatrixModel? matrix,
  }) {
    if (user == null) return const [];
    final canonical = resolveCanonicalRole(user);
    final defaults =
        List<String>.from(defaultRoleModules[canonical] ?? defaultRoleModules[roleEmployee]!);

    // Strictly enforce Employee baseline: NEVER allow overview, crm, customers,
    // finance, assets, sales, procurement, vendors, config, reports, settings.
    if (isRegularEmployee(user)) {
      return const [modHr, modProjects, modAi];
    }

    // Never allow HR-only users into general finance module.
    if (isHrRole(user) && !isTopManagement(user) && !isAccountingRole(user)) {
      defaults.remove(modFinance);
    }

    if (matrix == null || matrix.isEmpty) {
      return defaults;
    }

    // Apply backend RBAC matrix Read overrides where defined for this role,
    // while keeping hard security invariants intact.
    final roleKey = user.role.isNotEmpty ? user.role : canonical;
    return defaults.where((moduleId) {
      final explicit = _matrixAllows(matrix, roleKey, canonical, 'Read', moduleId);
      return explicit ?? true;
    }).toList();
  }

  static bool canAccessModule(
    UserModel? user,
    String moduleId, {
    RbacMatrixModel? matrix,
  }) {
    return allowedModules(user, matrix: matrix).contains(moduleId);
  }

  static bool hasMatrixPermission(
    UserModel? user, {
    required String action, // Read | Write | Approve | Delete
    required String moduleId,
    RbacMatrixModel? matrix,
    bool fallback = false,
  }) {
    if (user == null) return false;
    if (isTopManagement(user) && isAdmin(user)) return true;

    // Hard security blocks for Employee
    if (isRegularEmployee(user)) {
      if (!const [modHr, modProjects, modAi].contains(moduleId)) {
        return false;
      }
      if (action == 'Approve' || action == 'Delete') {
        return false;
      }
    }

    // Hard security block: HR-only cannot access Finance transactions
    if (moduleId == modFinance && !canViewAllFinancialTransactions(user)) {
      return false;
    }

    if (matrix != null && !matrix.isEmpty) {
      final canonical = resolveCanonicalRole(user);
      final explicit = _matrixAllows(matrix, user.role, canonical, action, moduleId);
      if (explicit != null) return explicit;
    }
    return fallback;
  }

  static bool? _matrixAllows(
    RbacMatrixModel matrix,
    String rawRole,
    String canonicalRole,
    String action,
    String moduleId,
  ) {
    final labels = moduleMatrixLabels[moduleId] ?? [moduleId];
    for (final roleCandidate in {rawRole, canonicalRole}) {
      if (roleCandidate.trim().isEmpty) continue;
      for (final label in labels) {
        final result = matrix.check(roleCandidate, action, label);
        if (result != null) return result;
      }
    }
    return null;
  }

  // --- HR Sub-tab scoping ---
  static List<String> allowedHrTabs(UserModel? user) {
    if (user == null) return const [];
    if (isTopManagement(user) || isHrRole(user)) {
      return allHrTabs;
    }
    if (isAccountingRole(user)) {
      return accountingHrTabs;
    }
    return employeeHrTabs;
  }

  static bool canAccessHrTab(UserModel? user, String tabId) {
    return allowedHrTabs(user).contains(tabId);
  }

  // --- HR Actions ---
  static bool canApproveHrRequests(UserModel? user) {
    return isTopManagement(user) || isHrRole(user);
  }

  static bool canManageHrRecords(UserModel? user) {
    return isTopManagement(user) || isHrRole(user);
  }

  static bool canViewPayroll(UserModel? user) {
    return isTopManagement(user) || isHrRole(user) || isAccountingRole(user);
  }

  // --- Reimbursements Two-Stage Approval ---
  /// Stage 1: HR Approve / Reject -> Top Management OR pure HR roles
  static bool canApproveReimbursementHr(UserModel? user) {
    return isTopManagement(user) || isHrRole(user);
  }

  /// Stage 2: Finance Settle / Reject -> Top Management OR pure Accounting roles
  /// HR-only users CANNOT settle payments.
  static bool canSettleReimbursementFinance(UserModel? user) {
    return isTopManagement(user) || isAccountingRole(user);
  }

  // --- Financial Transactions Visibility ---
  /// ONLY Top Management & Accounting roles.
  /// HR Managers see payroll/salaries/payslips/reimbursements ONLY.
  static bool canViewAllFinancialTransactions(UserModel? user) {
    return isTopManagement(user) || isAccountingRole(user);
  }

  // --- Projects Scoping ---
  static bool canManageProjects(
    UserModel? user, {
    RbacMatrixModel? matrix,
  }) {
    if (user == null || isRegularEmployee(user)) return false;
    final defaultCan = isTopManagement(user) ||
        isProjectLeadRole(user) ||
        isHrRole(user);
    return hasMatrixPermission(
      user,
      action: 'Write',
      moduleId: modProjects,
      matrix: matrix,
      fallback: defaultCan,
    );
  }

  static bool canViewProjectFinancials(UserModel? user) {
    if (user == null || isRegularEmployee(user)) return false;
    return isTopManagement(user) ||
        isAccountingRole(user) ||
        isProjectLeadRole(user);
  }

  static bool canSwitchUsers(UserModel? user) => isAdmin(user);
}
