import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/rbac/rbac_policy.dart';
import '../../core/services/payslip_pdf_service.dart';
import '../../core/theme/app_theme.dart';
import '../../models/employee_model.dart';
import '../../models/payslip_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/hrms_provider.dart';
import '../../providers/reimbursement_provider.dart';
import '../../widgets/common_widgets.dart';
import 'reimbursements_tab.dart';

class HrmsScreen extends StatefulWidget {
  const HrmsScreen({super.key});

  @override
  State<HrmsScreen> createState() => _HrmsScreenState();
}

class _HrmsScreenState extends State<HrmsScreen> {
  String _selectedTab = '';
  bool _showEmpSummary = true;

  // Shared search controller reset when switching tabs
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';

  // Employees filter/sort state
  String? _empDeptFilter;
  String? _empStatusFilter;
  String? _empLocationFilter;
  EmployeeSortField _empSort = EmployeeSortField.nameAsc;

  // Leaves filter/sort state (NO leave balance/quota tracking)
  String _leaveStatusFilter = 'all';
  LeaveSortField _leaveSort = LeaveSortField.startDateNewest;

  // WFH status filter
  String _wfhStatusFilter = 'all';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final tabs = context.read<AuthProvider>().allowedHrTabs;
      if (tabs.isNotEmpty) {
        setState(() => _selectedTab = tabs.first);
        _loadTab(tabs.first);
      }
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _switchTab(String tab) {
    final auth = context.read<AuthProvider>();
    if (!auth.canAccessHrTab(tab)) return;
    _searchCtrl.clear();
    setState(() {
      _selectedTab = tab;
      _searchQuery = '';
    });
    _loadTab(tab);
  }

  Future<void> _loadTab(String tabId) async {
    if (!mounted) return;
    final auth = context.read<AuthProvider>();
    final hrms = context.read<HrmsProvider>();
    switch (tabId) {
      case RbacPolicy.hrTabOverview:
        await Future.wait([
          if (auth.canAccessHrTab(RbacPolicy.hrTabEmployees))
            hrms.fetchEmployees(),
          if (auth.canAccessHrTab(RbacPolicy.hrTabDepartments))
            hrms.fetchDepartments(),
          if (auth.canViewPayroll) hrms.fetchPayrolls(),
          hrms.fetchLeaves(),
          hrms.fetchAttendance(),
          hrms.fetchWfhRequests(),
          hrms.fetchHolidays(),
          context.read<ReimbursementProvider>().fetchClaims(),
        ]);
        break;
      case RbacPolicy.hrTabEmployees:
        await Future.wait([
          hrms.fetchEmployees(),
          if (auth.canAccessHrTab(RbacPolicy.hrTabDepartments))
            hrms.fetchDepartments(),
        ]);
        break;
      case RbacPolicy.hrTabDepartments:
        await hrms.fetchDepartments();
        break;
      case RbacPolicy.hrTabAttendanceShifts:
        await Future.wait([
          hrms.fetchAttendance(),
          hrms.fetchShifts(),
          hrms.fetchWfhRequests(),
        ]);
        break;
      case RbacPolicy.hrTabLeaves:
        await hrms.fetchLeaves();
        break;
      case RbacPolicy.hrTabHolidays:
        await hrms.fetchHolidays();
        break;
      case RbacPolicy.hrTabPayroll:
        await hrms.fetchPayrolls();
        break;
      case RbacPolicy.hrTabPayslips:
        await Future.wait([
          hrms.fetchPayslips(),
          hrms.fetchPayslipSettings().catchError((_) {}),
        ]);
        break;
      case RbacPolicy.hrTabDocuments:
        await hrms.fetchDocuments();
        break;
      case RbacPolicy.hrTabTrainings:
        await hrms.fetchTrainings();
        break;
      case RbacPolicy.hrTabOnboarding:
        await hrms.fetchOnboarding();
        break;
      case RbacPolicy.hrTabReviews:
        await hrms.fetchReviews();
        break;
      case RbacPolicy.hrTabExits:
        await hrms.fetchExits();
        break;
      case RbacPolicy.hrTabEss:
        await Future.wait([
          hrms.fetchAttendance(),
          hrms.fetchLeaves(),
          hrms.fetchWfhRequests(),
          hrms.fetchPayslips(),
          hrms.fetchExits(),
        ]);
        break;
      default:
        break;
    }
  }

  String _tabLabel(String tabId) {
    return switch (tabId) {
      RbacPolicy.hrTabOverview => 'Overview',
      RbacPolicy.hrTabEmployees => 'Employees',
      RbacPolicy.hrTabDepartments => 'Departments',
      RbacPolicy.hrTabAttendanceShifts => 'Attendance & Shifts',
      RbacPolicy.hrTabLeaves => 'Leaves',
      RbacPolicy.hrTabHolidays => 'Holidays',
      RbacPolicy.hrTabPayroll => 'Payroll',
      RbacPolicy.hrTabPayslips => 'Payslips',
      RbacPolicy.hrTabReimbursements => 'Reimbursements',
      RbacPolicy.hrTabDocuments => 'Documents',
      RbacPolicy.hrTabTrainings => 'Trainings',
      RbacPolicy.hrTabOnboarding => 'Onboarding',
      RbacPolicy.hrTabReviews => 'Reviews',
      RbacPolicy.hrTabExits => 'Exits',
      RbacPolicy.hrTabEss => 'ESS',
      _ => tabId,
    };
  }

  int get _empFilterCount {
    var c = 0;
    if (_empDeptFilter != null) c++;
    if (_empStatusFilter != null) c++;
    if (_empLocationFilter != null) c++;
    return c;
  }

  String _empSortLabel(EmployeeSortField f) {
    return switch (f) {
      EmployeeSortField.nameAsc => 'Name (A → Z)',
      EmployeeSortField.nameDesc => 'Name (Z → A)',
      EmployeeSortField.departmentAsc => 'Department (A → Z)',
      EmployeeSortField.joinDateNewest => 'Join Date (Newest)',
      EmployeeSortField.statusAsc => 'Status (A → Z)',
    };
  }

  String _leaveSortLabel(LeaveSortField f) {
    return switch (f) {
      LeaveSortField.startDateNewest => 'Start Date (Newest)',
      LeaveSortField.startDateOldest => 'Start Date (Oldest)',
      LeaveSortField.daysHighToLow => 'Duration (Longest)',
      LeaveSortField.statusAsc => 'Status (A → Z)',
    };
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final hrms = context.watch<HrmsProvider>();
    final allowedTabs = auth.allowedHrTabs;

    if (allowedTabs.isEmpty) {
      return const AccessRestrictedView();
    }

    final currentTab =
        allowedTabs.contains(_selectedTab) ? _selectedTab : allowedTabs.first;
    final selectedIdx = allowedTabs.indexOf(currentTab);

    return Column(
      children: [
        PremiumTabBar(
          labels: allowedTabs.map(_tabLabel).toList(),
          selectedIndex: selectedIdx >= 0 ? selectedIdx : 0,
          onSelected: (index) => _switchTab(allowedTabs[index]),
        ),
        const Divider(height: 1),
        if (hrms.errorMessage != null &&
            currentTab != RbacPolicy.hrTabReimbursements)
          ErrorBanner(
            message: hrms.errorMessage!,
            isForbidden: hrms.isForbidden,
            onDismiss: hrms.clearError,
          ),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            switchInCurve: Curves.easeOutCubic,
            child: KeyedSubtree(
              key: ValueKey(currentTab),
              child: _buildTabBody(context, currentTab, auth, hrms),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTabBody(
    BuildContext context,
    String tabId,
    AuthProvider auth,
    HrmsProvider hrms,
  ) {
    if (!auth.canAccessHrTab(tabId)) {
      return const AccessRestrictedView();
    }

    return switch (tabId) {
      RbacPolicy.hrTabOverview => _buildHrOverview(auth, hrms),
      RbacPolicy.hrTabEmployees => _buildEmployeesTab(auth, hrms),
      RbacPolicy.hrTabDepartments => _buildDepartmentsTab(hrms),
      RbacPolicy.hrTabAttendanceShifts => _buildAttendanceShiftsTab(auth, hrms),
      RbacPolicy.hrTabLeaves => _buildLeavesTab(auth, hrms),
      RbacPolicy.hrTabHolidays => _buildHolidaysTab(hrms),
      RbacPolicy.hrTabPayroll => _buildPayrollTab(auth, hrms),
      RbacPolicy.hrTabPayslips => _buildPayslipsTab(auth, hrms),
      RbacPolicy.hrTabReimbursements => const ReimbursementsTab(),
      RbacPolicy.hrTabDocuments => _buildSearchableHrMapTab(
          hrms.documents,
          onRefresh: hrms.fetchDocuments,
          icon: Icons.description_outlined,
          emptyTitle: 'No employee documents',
          subtitle: 'HR & employee documentation',
        ),
      RbacPolicy.hrTabTrainings => _buildSearchableHrMapTab(
          hrms.trainings,
          onRefresh: hrms.fetchTrainings,
          icon: Icons.school_outlined,
          emptyTitle: 'No training programs',
          subtitle: 'Learning & development courses',
        ),
      RbacPolicy.hrTabOnboarding => _buildOnboardingTab(hrms),
      RbacPolicy.hrTabReviews => _buildSearchableHrMapTab(
          hrms.reviews,
          onRefresh: hrms.fetchReviews,
          icon: Icons.rate_review_outlined,
          emptyTitle: 'No performance reviews',
          subtitle: 'Employee review cycles',
        ),
      RbacPolicy.hrTabExits => _buildExitsTab(hrms),
      RbacPolicy.hrTabEss => _buildEssTab(auth, hrms),
      _ => const AccessRestrictedView(),
    };
  }

  // ===========================================================================
  // 1. HR EXECUTIVE OVERVIEW TAB
  // ===========================================================================
  Widget _buildHrOverview(AuthProvider auth, HrmsProvider hrms) {
    final reim = context.watch<ReimbursementProvider>();
    final symbol = auth.orgProfile.currencySymbol;
    final totalPendingApprovals =
        hrms.pendingLeavesCount + hrms.pendingWfhCount + reim.pendingHrCount;

    return RefreshIndicator(
      onRefresh: () => _loadTab(RbacPolicy.hrTabOverview),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          FadeSlideIn(
            child: GradientHeroBanner(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'HRMS Executive Summary',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.white.withValues(alpha: 0.8),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${hrms.employees.length} Workforce Records',
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.22),
                          ),
                        ),
                        child: Text(
                          '$totalPendingApprovals Pending',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _heroMetric(
                          'Active Staff',
                          '${hrms.activeEmployeesCount}',
                        ),
                      ),
                      Expanded(
                        child: _heroMetric(
                          'Departments',
                          '${hrms.uniqueEmployeeDepartments.length}',
                        ),
                      ),
                      if (auth.canViewPayroll)
                        Expanded(
                          child: _heroMetric(
                            'Net Payroll',
                            CurrencyFormatter.format(
                              hrms.totalPayrollNet,
                              symbol: symbol,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const SectionHeader(
            title: 'Key HR Metrics',
            subtitle: 'Tap any card to open the corresponding tab',
          ),
          const SizedBox(height: 12),
          GridView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              mainAxisExtent: 120,
            ),
            children: [
              if (auth.canAccessHrTab(RbacPolicy.hrTabEmployees))
                MetricCard(
                  label: 'Employees',
                  value: '${hrms.employees.length}',
                  icon: Icons.people_rounded,
                  accentColor: AppTheme.brandIndigo,
                  subtitle: '${hrms.activeEmployeesCount} active',
                  onTap: () => _switchTab(RbacPolicy.hrTabEmployees),
                ),
              MetricCard(
                label: 'Leave Requests',
                value: '${hrms.pendingLeavesCount}',
                icon: Icons.event_note_rounded,
                accentColor: AppTheme.accentAmber,
                subtitle: '${hrms.leaves.length} total requests',
                onTap: () => _switchTab(RbacPolicy.hrTabLeaves),
              ),
              MetricCard(
                label: 'Reimbursements',
                value: '${reim.pendingHrCount + reim.awaitingFinanceCount}',
                icon: Icons.receipt_long_rounded,
                accentColor: AppTheme.accentViolet,
                subtitle: CurrencyFormatter.format(
                  reim.totalClaimedAmount,
                  symbol: symbol,
                ),
                onTap: () => _switchTab(RbacPolicy.hrTabReimbursements),
              ),
              MetricCard(
                label: 'Attendance & WFH',
                value: '${hrms.attendance.length}',
                icon: Icons.access_time_rounded,
                accentColor: AppTheme.accentCyan,
                subtitle: '${hrms.pendingWfhCount} pending WFH',
                onTap: () => _switchTab(RbacPolicy.hrTabAttendanceShifts),
              ),
              if (auth.canViewPayroll)
                MetricCard(
                  label: 'Payroll Runs',
                  value: '${hrms.payrolls.length}',
                  icon: Icons.payments_rounded,
                  accentColor: AppTheme.accentEmerald,
                  subtitle: CurrencyFormatter.format(
                    hrms.totalPayrollGross,
                    symbol: symbol,
                  ),
                  onTap: () => _switchTab(RbacPolicy.hrTabPayroll),
                ),
              MetricCard(
                label: 'Holidays',
                value: '${hrms.holidays.length}',
                icon: Icons.celebration_rounded,
                accentColor: AppTheme.accentRose,
                subtitle: 'Company calendar',
                onTap: () => _switchTab(RbacPolicy.hrTabHolidays),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 2. EMPLOYEES TAB (Summary + Search + Multi-Facet Filter + Sort + Detail Sheet)
  // ===========================================================================
  Widget _buildEmployeesTab(AuthProvider auth, HrmsProvider hrms) {
    if (hrms.isLoading && hrms.employees.isEmpty) {
      return const ShimmerListPlaceholder(itemCount: 5);
    }

    final filtered = hrms.filterAndSortEmployees(
      query: _searchQuery,
      departmentFilter: _empDeptFilter,
      statusFilter: _empStatusFilter,
      locationFilter: _empLocationFilter,
      sortBy: _empSort,
    );

    return RefreshIndicator(
      onRefresh: hrms.fetchEmployees,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SectionHeader(
            title: 'Employee Directory',
            subtitle: 'Search, filter, and inspect workforce records',
            trailing: TextButton.icon(
              onPressed: () =>
                  setState(() => _showEmpSummary = !_showEmpSummary),
              icon: Icon(
                _showEmpSummary
                    ? Icons.keyboard_arrow_up_rounded
                    : Icons.keyboard_arrow_down_rounded,
                size: 18,
              ),
              label: Text(_showEmpSummary ? 'Hide' : 'Summary'),
            ),
          ),
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 220),
            crossFadeState: _showEmpSummary
                ? CrossFadeState.showFirst
                : CrossFadeState.showSecond,
            secondChild: const SizedBox(height: 8),
            firstChild: Column(
              children: [
                const SizedBox(height: 10),
                GridView(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    mainAxisExtent: 112,
                  ),
                  children: [
                    MetricCard(
                      label: 'Total Staff',
                      value: '${hrms.employees.length}',
                      icon: Icons.people_rounded,
                      accentColor: AppTheme.brandIndigo,
                      subtitle: '${hrms.activeEmployeesCount} active',
                    ),
                    MetricCard(
                      label: 'Departments',
                      value: '${hrms.uniqueEmployeeDepartments.length}',
                      icon: Icons.apartment_rounded,
                      accentColor: AppTheme.accentViolet,
                      subtitle: '${hrms.uniqueEmployeeLocations.length} locations',
                    ),
                  ],
                ),
                const SizedBox(height: 14),
              ],
            ),
          ),

          // Search + Filter + Sort Toolbar
          Row(
            children: [
              Expanded(
                child: _buildSearchBox('Search name, code, title, email...'),
              ),
              const SizedBox(width: 8),
              Badge(
                isLabelVisible: _empFilterCount > 0,
                label: Text('$_empFilterCount'),
                backgroundColor: AppTheme.brandIndigo,
                child: IconButton.outlined(
                  tooltip: 'Filter employees',
                  style: _toolbarBtnStyle(active: _empFilterCount > 0),
                  icon: Icon(
                    Icons.tune_rounded,
                    size: 20,
                    color: _empFilterCount > 0
                        ? AppTheme.brandIndigo
                        : AppTheme.textPrimary,
                  ),
                  onPressed: () => _openEmployeeFilterSheet(hrms),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.outlined(
                tooltip: 'Sort employees',
                style: _toolbarBtnStyle(),
                icon: const Icon(Icons.sort_rounded, size: 20),
                onPressed: _openEmployeeSortSheet,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Showing ${filtered.length} of ${hrms.employees.length} employees',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textMuted,
                  ),
                ),
              ),
              Text(
                _empSortLabel(_empSort),
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.brandIndigo,
                ),
              ),
            ],
          ),
          if (_empFilterCount > 0 || _searchQuery.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (_empDeptFilter != null)
                  InputChip(
                    label: Text('Dept: $_empDeptFilter'),
                    onDeleted: () => setState(() => _empDeptFilter = null),
                  ),
                if (_empStatusFilter != null)
                  InputChip(
                    label: Text('Status: $_empStatusFilter'),
                    onDeleted: () => setState(() => _empStatusFilter = null),
                  ),
                if (_empLocationFilter != null)
                  InputChip(
                    label: Text('Location: $_empLocationFilter'),
                    onDeleted: () => setState(() => _empLocationFilter = null),
                  ),
                ActionChip(
                  label: const Text('Clear all'),
                  avatar: const Icon(Icons.close_rounded, size: 14),
                  onPressed: () {
                    _searchCtrl.clear();
                    setState(() {
                      _searchQuery = '';
                      _empDeptFilter = null;
                      _empStatusFilter = null;
                      _empLocationFilter = null;
                    });
                  },
                ),
              ],
            ),
          ],
          const SizedBox(height: 12),

          if (filtered.isEmpty)
            EmptyStateView(
              icon: Icons.people_outline_rounded,
              title: hrms.employees.isEmpty
                  ? 'No employees found'
                  : 'No matching employees',
              subtitle: hrms.employees.isEmpty
                  ? 'Employee directory records from the server appear here.'
                  : 'Try clearing or adjusting your active search and filters.',
            )
          else
            ...filtered.map(
              (e) => FadeSlideIn(
                child: PremiumSurfaceCard(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  onTap: () => _openEmployeeDetailSheet(e, auth),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 22,
                        backgroundColor:
                            AppTheme.brandIndigo.withValues(alpha: 0.1),
                        child: Text(
                          (e.name.isNotEmpty ? e.name[0] : '?').toUpperCase(),
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppTheme.brandIndigo,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              e.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14.5,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              [
                                if (e.jobTitle.isNotEmpty) e.jobTitle,
                                if (e.department.isNotEmpty) e.department,
                              ].join(' • '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                            if (e.email.isNotEmpty || e.location.isNotEmpty)
                              Text(
                                [
                                  if (e.email.isNotEmpty) e.email,
                                  if (e.location.isNotEmpty) e.location,
                                ].join(' • '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppTheme.textMuted,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      StatusBadge(label: e.status),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _openEmployeeFilterSheet(HrmsProvider hrms) async {
    String? tempDept = _empDeptFilter;
    String? tempStatus = _empStatusFilter;
    String? tempLocation = _empLocationFilter;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sheetHandle(),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Filter Employees',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => setModalState(() {
                          tempDept = null;
                          tempStatus = null;
                          tempLocation = null;
                        }),
                        child: const Text('Reset All'),
                      ),
                    ],
                  ),
                  if (hrms.uniqueEmployeeDepartments.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    const Text(
                      'Department',
                      style:
                          TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ChoiceChip(
                          label: const Text('All'),
                          selected: tempDept == null,
                          onSelected: (_) =>
                              setModalState(() => tempDept = null),
                        ),
                        ...hrms.uniqueEmployeeDepartments.map(
                          (d) => ChoiceChip(
                            label: Text(d),
                            selected: tempDept == d,
                            onSelected: (_) =>
                                setModalState(() => tempDept = d),
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (hrms.uniqueEmployeeStatuses.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    const Text(
                      'Status',
                      style:
                          TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ChoiceChip(
                          label: const Text('All'),
                          selected: tempStatus == null,
                          onSelected: (_) =>
                              setModalState(() => tempStatus = null),
                        ),
                        ...hrms.uniqueEmployeeStatuses.map(
                          (s) => ChoiceChip(
                            label: Text(s.replaceAll('_', ' ')),
                            selected: tempStatus == s,
                            onSelected: (_) =>
                                setModalState(() => tempStatus = s),
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (hrms.uniqueEmployeeLocations.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    const Text(
                      'Location',
                      style:
                          TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ChoiceChip(
                          label: const Text('All'),
                          selected: tempLocation == null,
                          onSelected: (_) =>
                              setModalState(() => tempLocation = null),
                        ),
                        ...hrms.uniqueEmployeeLocations.map(
                          (loc) => ChoiceChip(
                            label: Text(loc),
                            selected: tempLocation == loc,
                            onSelected: (_) =>
                                setModalState(() => tempLocation = loc),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton(
                      onPressed: () {
                        setState(() {
                          _empDeptFilter = tempDept;
                          _empStatusFilter = tempStatus;
                          _empLocationFilter = tempLocation;
                        });
                        Navigator.of(ctx).pop();
                      },
                      child: const Text('Apply Filters'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openEmployeeSortSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sheetHandle(),
                const SizedBox(height: 16),
                const Text(
                  'Sort Employees By',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                ...EmployeeSortField.values.map((option) {
                  final selected = option == _empSort;
                  return ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      selected
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_off_rounded,
                      color:
                          selected ? AppTheme.brandIndigo : AppTheme.textMuted,
                    ),
                    title: Text(
                      _empSortLabel(option),
                      style: TextStyle(
                        fontWeight:
                            selected ? FontWeight.w600 : FontWeight.w500,
                        color: selected
                            ? AppTheme.brandIndigo
                            : AppTheme.textPrimary,
                      ),
                    ),
                    onTap: () {
                      setState(() => _empSort = option);
                      Navigator.of(ctx).pop();
                    },
                  );
                }),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openEmployeeDetailSheet(
    EmployeeModel emp,
    AuthProvider auth,
  ) async {
    final symbol = auth.orgProfile.currencySymbol;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sheetHandle(),
                const SizedBox(height: 16),
                Row(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor:
                          AppTheme.brandIndigo.withValues(alpha: 0.12),
                      child: Text(
                        (emp.name.isNotEmpty ? emp.name[0] : '?').toUpperCase(),
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.brandIndigo,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            emp.name,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (emp.jobTitle.isNotEmpty)
                            Text(
                              emp.jobTitle,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppTheme.textMuted,
                              ),
                            ),
                        ],
                      ),
                    ),
                    StatusBadge(label: emp.status),
                  ],
                ),
                const SizedBox(height: 16),
                PremiumSurfaceCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      _specRow('Employee Code', emp.employeeCode),
                      _specRow('Department', emp.department),
                      _specRow('Role', emp.role),
                      _specRow('Email', emp.email),
                      _specRow('Phone', emp.phone),
                      _specRow('Reporting Manager', emp.managerName),
                      _specRow('Location', emp.location),
                      _specRow('Join Date', emp.joinDate),
                      if (auth.canViewPayroll && emp.salary != null)
                        _specRow(
                          'Compensation',
                          CurrencyFormatter.format(emp.salary!, symbol: symbol),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // 3. DEPARTMENTS TAB
  // ===========================================================================
  Widget _buildDepartmentsTab(HrmsProvider hrms) {
    if (hrms.isLoading && hrms.departments.isEmpty) {
      return const ShimmerListPlaceholder();
    }
    final q = _searchQuery.trim().toLowerCase();
    final filtered = hrms.departments.where((d) {
      if (q.isEmpty) return true;
      return '${d.name} ${d.headName} ${d.code} ${d.description}'
          .toLowerCase()
          .contains(q);
    }).toList();

    return RefreshIndicator(
      onRefresh: hrms.fetchDepartments,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SectionHeader(
            title: 'Departments (${hrms.departments.length})',
            subtitle: 'Organizational units & leadership',
          ),
          const SizedBox(height: 12),
          _buildSearchBox('Search departments or heads...'),
          const SizedBox(height: 12),
          if (filtered.isEmpty)
            const EmptyStateView(
              icon: Icons.apartment_outlined,
              title: 'No departments found',
            )
          else
            ...filtered.map(
              (d) => FadeSlideIn(
                child: PremiumSurfaceCard(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppTheme.accentViolet.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.apartment_rounded,
                          size: 20,
                          color: AppTheme.accentViolet,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              d.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14.5,
                              ),
                            ),
                            if (d.headName.isNotEmpty ||
                                d.description.isNotEmpty)
                              Text(
                                [
                                  if (d.headName.isNotEmpty)
                                    'Head: ${d.headName}',
                                  if (d.description.isNotEmpty) d.description,
                                ].join(' • '),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.textMuted,
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (d.employeeCount > 0)
                        StatusBadge(label: '${d.employeeCount} members'),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 4. ATTENDANCE, SHIFTS & WFH TAB
  // ===========================================================================
  Widget _buildAttendanceShiftsTab(AuthProvider auth, HrmsProvider hrms) {
    final q = _searchQuery.trim().toLowerCase();
    final filteredAttendance = hrms.attendance.where((a) {
      if (q.isEmpty) return true;
      return '${a.date} ${a.employeeName} ${a.location} ${a.status}'
          .toLowerCase()
          .contains(q);
    }).toList();

    final filteredWfh = hrms.wfhRequests.where((w) {
      if (_wfhStatusFilter == 'pending' && !w.isPending) return false;
      if (_wfhStatusFilter == 'approved' &&
          (w.isPending || !w.status.toLowerCase().contains('approv'))) {
        return false;
      }
      if (_wfhStatusFilter == 'rejected' &&
          (w.isPending || !w.status.toLowerCase().contains('reject'))) {
        return false;
      }
      if (q.isNotEmpty) {
        return '${w.date} ${w.employeeName} ${w.reason} ${w.status}'
            .toLowerCase()
            .contains(q);
      }
      return true;
    }).toList();

    return RefreshIndicator(
      onRefresh: () => _loadTab(RbacPolicy.hrTabAttendanceShifts),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          FadeSlideIn(
            child: GradientHeroBanner(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Daily Attendance & WFH',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${hrms.attendance.length} logs • ${hrms.shifts.length} shifts • ${hrms.pendingWfhCount} pending WFH',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white.withValues(alpha: 0.78),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppTheme.brandNavy,
                        ),
                        onPressed: hrms.isLoading
                            ? null
                            : () => hrms.clockAction(action: 'clock_in'),
                        icon: const Icon(Icons.login_rounded, size: 18),
                        label: const Text('Clock In'),
                      ),
                      FilledButton.tonalIcon(
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: 0.16),
                          foregroundColor: Colors.white,
                        ),
                        onPressed: hrms.isLoading
                            ? null
                            : () => hrms.clockAction(action: 'clock_out'),
                        icon: const Icon(Icons.logout_rounded, size: 18),
                        label: const Text('Clock Out'),
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.35),
                          ),
                        ),
                        onPressed: _showWfhDialog,
                        icon: const Icon(Icons.home_work_outlined, size: 18),
                        label: const Text('Request WFH'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          _buildSearchBox('Search attendance dates, locations, or WFH...'),
          const SizedBox(height: 16),
          SectionHeader(
            title: 'Attendance Records (${filteredAttendance.length})',
          ),
          const SizedBox(height: 8),
          if (filteredAttendance.isEmpty)
            const PremiumSurfaceCard(
              child: Text(
                'No attendance records found.',
                style: TextStyle(color: AppTheme.textMuted),
              ),
            )
          else
            ...filteredAttendance.map(
              (a) => PremiumSurfaceCard(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: AppTheme.accentCyan.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: const Icon(
                        Icons.access_time_rounded,
                        size: 18,
                        color: AppTheme.accentCyan,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            [
                              if (a.date.isNotEmpty) a.date,
                              if (a.employeeName.isNotEmpty) a.employeeName,
                            ].join(' • '),
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13.5,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'In: ${a.clockIn.isNotEmpty ? a.clockIn : '-'}  •  Out: ${a.clockOut.isNotEmpty ? a.clockOut : '-'}${a.location.isNotEmpty ? '  •  ${a.location}' : ''}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (a.status.isNotEmpty) StatusBadge(label: a.status),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 18),
          SectionHeader(title: 'Assigned Shifts (${hrms.shifts.length})'),
          const SizedBox(height: 8),
          if (hrms.shifts.isEmpty)
            const PremiumSurfaceCard(
              child: Text(
                'No shift assignments available.',
                style: TextStyle(color: AppTheme.textMuted),
              ),
            )
          else
            ...hrms.shifts.map(
              (s) => PremiumSurfaceCard(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: AppTheme.brandIndigo.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: const Icon(
                        Icons.schedule_rounded,
                        size: 18,
                        color: AppTheme.brandIndigo,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.name.isNotEmpty ? s.name : 'Shift Assignment',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          Text(
                            [
                              if (s.startTime.isNotEmpty ||
                                  s.endTime.isNotEmpty)
                                '${s.startTime} - ${s.endTime}',
                              if (s.days.isNotEmpty) s.days,
                              if (s.employeeName.isNotEmpty) s.employeeName,
                            ].join(' • '),
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 18),
          SectionHeader(
            title: 'Work From Home Requests (${filteredWfh.length})',
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: const ['all', 'pending', 'approved', 'rejected']
                .map(
                  (st) => ChoiceChip(
                    label: Text(st[0].toUpperCase() + st.substring(1)),
                    selected: _wfhStatusFilter == st,
                    onSelected: (_) => setState(() => _wfhStatusFilter = st),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 10),
          if (filteredWfh.isEmpty)
            const PremiumSurfaceCard(
              child: Text(
                'No WFH requests found.',
                style: TextStyle(color: AppTheme.textMuted),
              ),
            )
          else
            ...filteredWfh.map(
              (w) => PremiumSurfaceCard(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${w.date}${w.employeeName.isNotEmpty ? ' • ${w.employeeName}' : ''}',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        StatusBadge(label: w.status),
                      ],
                    ),
                    if (w.reason.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        w.reason,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                    if (w.isPending) ...[
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        children: [
                          if (auth.canApproveHrRequests) ...[
                            FilledButton.tonal(
                              onPressed: () => hrms.approveWfhRequest(
                                w.id,
                                status: 'approved',
                              ),
                              child: const Text('Approve'),
                            ),
                            OutlinedButton(
                              onPressed: () => hrms.approveWfhRequest(
                                w.id,
                                status: 'rejected',
                              ),
                              child: const Text('Reject'),
                            ),
                          ],
                          TextButton(
                            onPressed: () => hrms.deleteWfhRequest(w.id),
                            child: const Text('Delete'),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _showWfhDialog() async {
    final dateCtrl = TextEditingController(
      text: DateFormat('yyyy-MM-dd').format(DateTime.now()),
    );
    final reasonCtrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Request Work From Home'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: dateCtrl,
              decoration: const InputDecoration(labelText: 'Date (YYYY-MM-DD)'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: reasonCtrl,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Reason *'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (reasonCtrl.text.trim().isEmpty) return;
              final ok = await context.read<HrmsProvider>().submitWfhRequest(
                    date: dateCtrl.text.trim(),
                    reason: reasonCtrl.text.trim(),
                  );
              if (ok && ctx.mounted) Navigator.of(ctx).pop();
            },
            child: const Text('Submit'),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 5. LEAVES TAB (Summary + Search + Status Filter + Sort; NO leave balances/quotas)
  // ===========================================================================
  Widget _buildLeavesTab(AuthProvider auth, HrmsProvider hrms) {
    if (hrms.isLoading && hrms.leaves.isEmpty) {
      return const ShimmerListPlaceholder();
    }

    final filtered = hrms.filterAndSortLeaves(
      query: _searchQuery,
      statusFilter: _leaveStatusFilter,
      sortBy: _leaveSort,
    );

    return RefreshIndicator(
      onRefresh: hrms.fetchLeaves,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SectionHeader(
            title: 'Leave Requests',
            subtitle: auth.isRegularEmployee
                ? 'Submit and track your leave requests'
                : 'Review and approve team leave requests',
            trailing: FilledButton.icon(
              onPressed: _showLeaveDialog,
              icon: const Icon(Icons.add_rounded, size: 17),
              label: const Text('Apply'),
            ),
          ),
          const SizedBox(height: 12),
          GridView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              mainAxisExtent: 98,
            ),
            children: [
              MetricCard(
                label: 'Pending',
                value: '${hrms.pendingLeavesCount}',
                icon: Icons.hourglass_top_rounded,
                accentColor: AppTheme.accentAmber,
                onTap: () => setState(() => _leaveStatusFilter = 'pending'),
              ),
              MetricCard(
                label: 'Approved',
                value: '${hrms.approvedLeavesCount}',
                icon: Icons.check_circle_rounded,
                accentColor: AppTheme.accentEmerald,
                onTap: () => setState(() => _leaveStatusFilter = 'approved'),
              ),
              MetricCard(
                label: 'Rejected',
                value: '${hrms.rejectedLeavesCount}',
                icon: Icons.cancel_rounded,
                accentColor: AppTheme.accentRose,
                onTap: () => setState(() => _leaveStatusFilter = 'rejected'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _buildSearchBox('Search leave type, employee, reason...'),
              ),
              const SizedBox(width: 8),
              IconButton.outlined(
                tooltip: 'Sort leaves',
                style: _toolbarBtnStyle(),
                icon: const Icon(Icons.sort_rounded, size: 20),
                onPressed: _openLeaveSortSheet,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: const ['all', 'pending', 'approved', 'rejected']
                .map(
                  (st) => ChoiceChip(
                    label: Text(st[0].toUpperCase() + st.substring(1)),
                    selected: _leaveStatusFilter == st,
                    onSelected: (_) => setState(() => _leaveStatusFilter = st),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Showing ${filtered.length} of ${hrms.leaves.length} requests',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textMuted,
                  ),
                ),
              ),
              Text(
                _leaveSortLabel(_leaveSort),
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.brandIndigo,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (filtered.isEmpty)
            EmptyStateView(
              icon: Icons.event_available_outlined,
              title: hrms.leaves.isEmpty
                  ? 'No leave requests'
                  : 'No matching leave requests',
              subtitle: hrms.leaves.isEmpty
                  ? 'Submitted leave requests will appear here.'
                  : 'Try resetting your search or status filter.',
              actionLabel: hrms.leaves.isEmpty ? 'Apply Leave' : 'Reset Filter',
              onAction: hrms.leaves.isEmpty
                  ? _showLeaveDialog
                  : () {
                      _searchCtrl.clear();
                      setState(() {
                        _searchQuery = '';
                        _leaveStatusFilter = 'all';
                      });
                    },
            )
          else
            ...filtered.map(
              (l) => FadeSlideIn(
                child: PremiumSurfaceCard(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(9),
                            decoration: BoxDecoration(
                              color: AppTheme.accentAmber.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: const Icon(
                              Icons.event_note_rounded,
                              size: 18,
                              color: AppTheme.accentAmber,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${l.leaveType.isNotEmpty ? l.leaveType : 'Leave'} (${l.days} day${l.days == 1 ? '' : 's'})',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14.5,
                                  ),
                                ),
                                Text(
                                  [
                                    if (l.employeeName.isNotEmpty)
                                      l.employeeName,
                                    '${l.startDate} → ${l.endDate}',
                                  ].join(' • '),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          StatusBadge(label: l.approvalStatus),
                        ],
                      ),
                      if (l.reason.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          l.reason,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                      if (l.isPending) ...[
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          children: [
                            if (auth.canApproveHrRequests) ...[
                              FilledButton.tonal(
                                onPressed: () => hrms.updateLeaveApproval(
                                  l.id,
                                  approvalStatus: 'approved',
                                ),
                                child: const Text('Approve'),
                              ),
                              OutlinedButton(
                                onPressed: () => hrms.updateLeaveApproval(
                                  l.id,
                                  approvalStatus: 'rejected',
                                ),
                                child: const Text('Reject'),
                              ),
                            ],
                            TextButton(
                              onPressed: () => hrms.deleteLeaveRequest(l.id),
                              child: const Text('Delete'),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _openLeaveSortSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sheetHandle(),
                const SizedBox(height: 16),
                const Text(
                  'Sort Leave Requests',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                ...LeaveSortField.values.map((option) {
                  final selected = option == _leaveSort;
                  return ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      selected
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_off_rounded,
                      color:
                          selected ? AppTheme.brandIndigo : AppTheme.textMuted,
                    ),
                    title: Text(
                      _leaveSortLabel(option),
                      style: TextStyle(
                        fontWeight:
                            selected ? FontWeight.w600 : FontWeight.w500,
                      ),
                    ),
                    onTap: () {
                      setState(() => _leaveSort = option);
                      Navigator.of(ctx).pop();
                    },
                  );
                }),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showLeaveDialog() async {
    final typeCtrl = TextEditingController(text: 'Annual Leave');
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final startCtrl = TextEditingController(text: today);
    final endCtrl = TextEditingController(text: today);
    final daysCtrl = TextEditingController(text: '1');
    final reasonCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Submit Leave Request'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: typeCtrl,
                decoration: const InputDecoration(labelText: 'Leave Type *'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: startCtrl,
                decoration:
                    const InputDecoration(labelText: 'Start Date (YYYY-MM-DD)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: endCtrl,
                decoration:
                    const InputDecoration(labelText: 'End Date (YYYY-MM-DD)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: daysCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Days'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: reasonCtrl,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Reason *'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final days = double.tryParse(daysCtrl.text.trim()) ?? 1;
              if (typeCtrl.text.trim().isEmpty ||
                  reasonCtrl.text.trim().isEmpty) {
                return;
              }
              final ok = await context.read<HrmsProvider>().submitLeaveRequest(
                    leaveType: typeCtrl.text.trim(),
                    startDate: startCtrl.text.trim(),
                    endDate: endCtrl.text.trim(),
                    days: days,
                    reason: reasonCtrl.text.trim(),
                  );
              if (ok && ctx.mounted) Navigator.of(ctx).pop();
            },
            child: const Text('Submit'),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 6. HOLIDAYS, PAYROLL & PAYSLIPS TABS
  // ===========================================================================
  Widget _buildHolidaysTab(HrmsProvider hrms) {
    if (hrms.isLoading && hrms.holidays.isEmpty) {
      return const ShimmerListPlaceholder();
    }
    final q = _searchQuery.trim().toLowerCase();
    final filtered = hrms.holidays.where((h) {
      if (q.isEmpty) return true;
      return '${h.name} ${h.date} ${h.location} ${h.type}'
          .toLowerCase()
          .contains(q);
    }).toList();

    return RefreshIndicator(
      onRefresh: hrms.fetchHolidays,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SectionHeader(
            title: 'Company Holidays (${hrms.holidays.length})',
            subtitle: 'Observed public and regional holidays',
          ),
          const SizedBox(height: 12),
          _buildSearchBox('Search holidays by name, date, or region...'),
          const SizedBox(height: 12),
          if (filtered.isEmpty)
            const EmptyStateView(
              icon: Icons.celebration_outlined,
              title: 'No company holidays listed',
            )
          else
            ...filtered.map(
              (h) => FadeSlideIn(
                child: PremiumSurfaceCard(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppTheme.accentRose.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.celebration_rounded,
                          size: 20,
                          color: AppTheme.accentRose,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              h.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14.5,
                              ),
                            ),
                            Text(
                              [
                                if (h.date.isNotEmpty) h.date,
                                if (h.location.isNotEmpty) h.location,
                                if (h.description.isNotEmpty) h.description,
                              ].join(' • '),
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (h.type.isNotEmpty) StatusBadge(label: h.type),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPayrollTab(AuthProvider auth, HrmsProvider hrms) {
    if (!auth.canViewPayroll) {
      return const AccessRestrictedView();
    }
    if (hrms.isLoading && hrms.payrolls.isEmpty) {
      return const ShimmerListPlaceholder();
    }
    final symbol = auth.orgProfile.currencySymbol;
    final q = _searchQuery.trim().toLowerCase();
    final filtered = hrms.payrolls.where((p) {
      if (q.isEmpty) return true;
      return '${p.period} ${p.employeeName} ${p.department} ${p.status}'
          .toLowerCase()
          .contains(q);
    }).toList();

    return RefreshIndicator(
      onRefresh: hrms.fetchPayrolls,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          FadeSlideIn(
            child: GradientHeroBanner(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Total Net Payroll',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white.withValues(alpha: 0.78),
                    ),
                  ),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      CurrencyFormatter.format(
                        hrms.totalPayrollNet,
                        symbol: symbol,
                      ),
                      style: const TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _heroMetric(
                          'Total Gross',
                          CurrencyFormatter.format(
                            hrms.totalPayrollGross,
                            symbol: symbol,
                          ),
                        ),
                      ),
                      Expanded(
                        child: _heroMetric(
                          'Deductions',
                          CurrencyFormatter.format(
                            hrms.totalPayrollDeductions,
                            symbol: symbol,
                          ),
                        ),
                      ),
                      Expanded(
                        child: _heroMetric('Runs', '${hrms.payrolls.length}'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          _buildSearchBox('Search payroll period, employee, department...'),
          const SizedBox(height: 12),
          if (filtered.isEmpty)
            const EmptyStateView(
              icon: Icons.payments_outlined,
              title: 'No payroll runs found',
            )
          else
            ...filtered.map(
              (p) => PremiumSurfaceCard(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppTheme.accentEmerald.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.payments_rounded,
                        size: 20,
                        color: AppTheme.accentEmerald,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.period.isNotEmpty ? p.period : 'Payroll Record',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14.5,
                            ),
                          ),
                          Text(
                            '${p.employeeName.isNotEmpty ? '${p.employeeName} • ' : ''}Gross: ${CurrencyFormatter.format(p.totalGross, symbol: symbol)} • Net: ${CurrencyFormatter.format(p.totalNet, symbol: symbol)}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    StatusBadge(label: p.status),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPayslipsTab(AuthProvider auth, HrmsProvider hrms) {
    if (hrms.isLoading && hrms.payslips.isEmpty) {
      return const ShimmerListPlaceholder();
    }
    final symbol = auth.orgProfile.currencySymbol;
    final q = _searchQuery.trim().toLowerCase();
    final filtered = hrms.payslips.where((ps) {
      if (q.isEmpty) return true;
      return '${ps.displayPeriod} ${ps.employeeName} ${ps.status}'
          .toLowerCase()
          .contains(q);
    }).toList();

    return RefreshIndicator(
      onRefresh: hrms.fetchPayslips,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SectionHeader(
            title: 'Payslips (${hrms.payslips.length})',
            subtitle: auth.isRegularEmployee
                ? 'Your personal salary statements'
                : 'Generated employee payslips',
          ),
          const SizedBox(height: 12),
          if (hrms.payslips.isNotEmpty) ...[
            GridView(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                mainAxisExtent: 112,
              ),
              children: [
                MetricCard(
                  label: 'Latest Net Pay',
                  value: CurrencyFormatter.format(
                    hrms.payslips.first.netPay,
                    symbol: symbol,
                  ),
                  icon: Icons.account_balance_wallet_rounded,
                  accentColor: AppTheme.accentEmerald,
                  subtitle: hrms.payslips.first.displayPeriod,
                ),
                MetricCard(
                  label: 'Total Net',
                  value: CurrencyFormatter.format(
                    hrms.totalPayslipsNet,
                    symbol: symbol,
                  ),
                  icon: Icons.receipt_rounded,
                  accentColor: AppTheme.brandIndigo,
                  subtitle: '${hrms.payslips.length} statements',
                ),
              ],
            ),
            const SizedBox(height: 14),
          ],
          _buildSearchBox('Search payslips by month, year, or name...'),
          const SizedBox(height: 12),
          if (filtered.isEmpty)
            const EmptyStateView(
              icon: Icons.receipt_outlined,
              title: 'No payslips available',
              subtitle: 'Generated payslips will appear here.',
            )
          else
            ...filtered.map(
              (ps) => FadeSlideIn(
                child: PremiumSurfaceCard(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  onTap: () => _openPayslipDetail(ps, symbol),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppTheme.brandIndigo.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.receipt_long_rounded,
                          size: 20,
                          color: AppTheme.brandIndigo,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              ps.displayPeriod.isNotEmpty
                                  ? ps.displayPeriod
                                  : 'Payslip',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14.5,
                              ),
                            ),
                            Text(
                              '${ps.employeeName.isNotEmpty ? '${ps.employeeName} • ' : ''}Net: ${CurrencyFormatter.format(ps.netPay, symbol: symbol)}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppTheme.brandIndigo,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (ps.status.isNotEmpty) ...[
                        StatusBadge(label: ps.status),
                        const SizedBox(width: 6),
                      ],
                      IconButton.outlined(
                        tooltip: 'Download PDF',
                        style: IconButton.styleFrom(
                          foregroundColor: AppTheme.brandIndigo,
                          side: BorderSide(
                            color: AppTheme.brandIndigo.withValues(alpha: 0.3),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        icon: const Icon(
                          Icons.picture_as_pdf_rounded,
                          size: 19,
                        ),
                        onPressed: () => _downloadPayslipPdf(ps),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _downloadPayslipPdf(PayslipModel ps) async {
    try {
      final auth = context.read<AuthProvider>();
      final hrms = context.read<HrmsProvider>();
      await PayslipPdfService.downloadOrSharePayslip(
        payslip: ps,
        orgProfile: auth.orgProfile,
        settings: hrms.payslipSettings,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not export payslip PDF: $e')),
      );
    }
  }

  Future<void> _previewPayslipPdf(PayslipModel ps) async {
    try {
      final auth = context.read<AuthProvider>();
      final hrms = context.read<HrmsProvider>();
      await PayslipPdfService.previewOrPrintPayslip(
        payslip: ps,
        orgProfile: auth.orgProfile,
        settings: hrms.payslipSettings,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not preview payslip PDF: $e')),
      );
    }
  }

  Future<void> _openPayslipDetail(PayslipModel ps, String symbol) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sheetHandle(),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        ps.displayPeriod.isNotEmpty
                            ? 'Payslip • ${ps.displayPeriod}'
                            : 'Payslip Breakdown',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (ps.status.isNotEmpty) StatusBadge(label: ps.status),
                  ],
                ),
                const SizedBox(height: 14),
                PremiumSurfaceCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      _specRow('Employee', ps.employeeName),
                      _specRow('Employee Code', ps.employeeCode),
                      _specRow('Department', ps.department),
                      _specRow('Designation', ps.designation),
                      _specRow('Pay Period', ps.displayPeriod),
                      if (ps.basicSalary > 0)
                        _specRow(
                          'Basic Salary',
                          CurrencyFormatter.format(
                            ps.basicSalary,
                            symbol: symbol,
                          ),
                        ),
                      if (ps.hra > 0)
                        _specRow(
                          'HRA',
                          CurrencyFormatter.format(ps.hra, symbol: symbol),
                        ),
                      if (ps.allowances > 0)
                        _specRow(
                          'Allowances',
                          CurrencyFormatter.format(
                            ps.allowances,
                            symbol: symbol,
                          ),
                        ),
                      _specRow(
                        'Gross Pay',
                        CurrencyFormatter.format(ps.grossPay, symbol: symbol),
                      ),
                      _specRow(
                        'Deductions',
                        CurrencyFormatter.format(ps.deductions, symbol: symbol),
                      ),
                      _specRow(
                        'Net Pay',
                        CurrencyFormatter.format(ps.netPay, symbol: symbol),
                      ),
                      _specRow('Paid Date', ps.paidDate),
                      _specRow('Payment Mode', ps.paymentMethod),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () {
                          Navigator.of(ctx).pop();
                          _downloadPayslipPdf(ps);
                        },
                        icon: const Icon(Icons.download_rounded, size: 18),
                        label: const Text('Download PDF'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.of(ctx).pop();
                          _previewPayslipPdf(ps);
                        },
                        icon: const Icon(Icons.print_outlined, size: 18),
                        label: const Text('Print / Save'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // 7. ONBOARDING, EXITS, ESS & GENERIC HR LISTS
  // ===========================================================================
  Widget _buildOnboardingTab(HrmsProvider hrms) {
    if (hrms.isLoading && hrms.onboardingTasks.isEmpty) {
      return const ShimmerListPlaceholder();
    }
    return RefreshIndicator(
      onRefresh: hrms.fetchOnboarding,
      child: hrms.onboardingTasks.isEmpty
          ? const EmptyStateView(
              icon: Icons.checklist_outlined,
              title: 'No onboarding tasks',
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: hrms.onboardingTasks.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final item = hrms.onboardingTasks[i];
                final id = (item['id'] ?? item['_id'] ?? '').toString();
                final done = item['completed'] == true ||
                    item['status']?.toString().toLowerCase() == 'completed';
                return PremiumSurfaceCard(
                  padding: EdgeInsets.zero,
                  child: CheckboxListTile(
                    value: done,
                    onChanged: id.isEmpty
                        ? null
                        : (_) => hrms.toggleOnboardingTask(id),
                    title: Text(
                      (item['title'] ?? item['name'] ?? 'Task').toString(),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: item['employeeName'] != null
                        ? Text(item['employeeName'].toString())
                        : null,
                  ),
                );
              },
            ),
    );
  }

  Widget _buildExitsTab(HrmsProvider hrms) {
    return RefreshIndicator(
      onRefresh: hrms.fetchExits,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SectionHeader(
            title: 'Exit Requests (${hrms.exits.length})',
            subtitle: 'Resignation & offboarding workflows',
            trailing: FilledButton.icon(
              onPressed: _showExitDialog,
              icon: const Icon(Icons.exit_to_app_rounded, size: 17),
              label: const Text('Submit'),
            ),
          ),
          const SizedBox(height: 12),
          if (hrms.isLoading && hrms.exits.isEmpty)
            const Center(child: CircularProgressIndicator())
          else if (hrms.exits.isEmpty)
            const EmptyStateView(
              icon: Icons.exit_to_app_outlined,
              title: 'No exit requests',
            )
          else
            ...hrms.exits.map(
              (ex) => PremiumSurfaceCard(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ex.employeeName.isNotEmpty
                                ? ex.employeeName
                                : 'Exit Request',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            'LWD: ${ex.lastWorkingDate}${ex.reason.isNotEmpty ? ' • ${ex.reason}' : ''}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    StatusBadge(label: ex.status),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _showExitDialog() async {
    final dateCtrl = TextEditingController(
      text: DateFormat('yyyy-MM-dd')
          .format(DateTime.now().add(const Duration(days: 30))),
    );
    final reasonCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Submit Exit Request'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: dateCtrl,
              decoration: const InputDecoration(
                labelText: 'Last Working Date (YYYY-MM-DD)',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: reasonCtrl,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Reason *'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (reasonCtrl.text.trim().isEmpty) return;
              final ok = await context.read<HrmsProvider>().submitExitRequest(
                    lastWorkingDate: dateCtrl.text.trim(),
                    reason: reasonCtrl.text.trim(),
                  );
              if (ok && ctx.mounted) Navigator.of(ctx).pop();
            },
            child: const Text('Submit'),
          ),
        ],
      ),
    );
  }

  Widget _buildEssTab(AuthProvider auth, HrmsProvider hrms) {
    final user = auth.user;
    return RefreshIndicator(
      onRefresh: () => _loadTab(RbacPolicy.hrTabEss),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          FadeSlideIn(
            child: GradientHeroBanner(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Employee Self-Service (ESS)',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${user?.name ?? ''} • ${auth.canonicalRole}',
                    style: const TextStyle(
                      fontSize: 13,
                      color: Colors.white,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    [
                      if (user?.email.isNotEmpty == true) user!.email,
                      if (user?.department.isNotEmpty == true)
                        user!.department,
                    ].join(' • '),
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white.withValues(alpha: 0.78),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppTheme.brandNavy,
                        ),
                        onPressed: () => hrms.clockAction(action: 'clock_in'),
                        icon: const Icon(Icons.login_rounded, size: 16),
                        label: const Text('Clock In'),
                      ),
                      FilledButton.tonalIcon(
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: 0.16),
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () => hrms.clockAction(action: 'clock_out'),
                        icon: const Icon(Icons.logout_rounded, size: 16),
                        label: const Text('Clock Out'),
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.35),
                          ),
                        ),
                        onPressed: _showLeaveDialog,
                        icon: const Icon(Icons.event_note_rounded, size: 16),
                        label: const Text('Request Leave'),
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.35),
                          ),
                        ),
                        onPressed: _showWfhDialog,
                        icon: const Icon(Icons.home_work_outlined, size: 16),
                        label: const Text('Request WFH'),
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.35),
                          ),
                        ),
                        onPressed: _showExitDialog,
                        icon: const Icon(Icons.exit_to_app_rounded, size: 16),
                        label: const Text('Submit Exit'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const SectionHeader(
            title: 'My Activity',
            subtitle: 'Tap any card to open your records',
          ),
          const SizedBox(height: 10),
          GridView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              mainAxisExtent: 116,
            ),
            children: [
              MetricCard(
                label: 'My Attendance',
                value: '${hrms.attendance.length}',
                icon: Icons.access_time_rounded,
                accentColor: AppTheme.accentCyan,
                onTap: () => _switchTab(RbacPolicy.hrTabAttendanceShifts),
              ),
              MetricCard(
                label: 'My Leaves',
                value: '${hrms.leaves.length}',
                icon: Icons.event_busy_rounded,
                accentColor: AppTheme.accentAmber,
                onTap: () => _switchTab(RbacPolicy.hrTabLeaves),
              ),
              MetricCard(
                label: 'My Payslips',
                value: '${hrms.payslips.length}',
                icon: Icons.receipt_outlined,
                accentColor: AppTheme.accentEmerald,
                onTap: () => _switchTab(RbacPolicy.hrTabPayslips),
              ),
              MetricCard(
                label: 'My WFH',
                value: '${hrms.wfhRequests.length}',
                icon: Icons.home_work_outlined,
                accentColor: AppTheme.accentViolet,
                onTap: () => _switchTab(RbacPolicy.hrTabAttendanceShifts),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSearchableHrMapTab(
    List<Map<String, dynamic>> rawItems, {
    required Future<void> Function() onRefresh,
    required IconData icon,
    required String emptyTitle,
    required String subtitle,
  }) {
    final q = _searchQuery.trim().toLowerCase();
    final items = q.isEmpty
        ? rawItems
        : rawItems
            .where((r) =>
                r.values.any((v) => v.toString().toLowerCase().contains(q)))
            .toList();

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SectionHeader(
            title: '${rawItems.length} Records',
            subtitle: subtitle,
          ),
          const SizedBox(height: 12),
          _buildSearchBox('Search records...'),
          const SizedBox(height: 12),
          if (items.isEmpty)
            EmptyStateView(icon: icon, title: emptyTitle)
          else
            ...items.map((e) => GenericRecordCard(record: e, icon: icon)),
        ],
      ),
    );
  }

  // --- Shared UI Helpers ---
  Widget _buildSearchBox(String hint) {
    return TextField(
      controller: _searchCtrl,
      onChanged: (v) => setState(() => _searchQuery = v),
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: const Icon(Icons.search_rounded, size: 20),
        suffixIcon: _searchQuery.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.close_rounded, size: 18),
                onPressed: () {
                  _searchCtrl.clear();
                  setState(() => _searchQuery = '');
                },
              )
            : null,
        fillColor: Colors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
    );
  }

  ButtonStyle _toolbarBtnStyle({bool active = false}) {
    return IconButton.styleFrom(
      backgroundColor: active
          ? AppTheme.brandIndigo.withValues(alpha: 0.1)
          : Colors.white,
      side: BorderSide(
        color: active ? AppTheme.brandIndigo : AppTheme.cardBorder,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(13),
      ),
      padding: const EdgeInsets.all(12),
    );
  }

  Widget _sheetHandle() {
    return Center(
      child: Container(
        width: 40,
        height: 4,
        decoration: BoxDecoration(
          color: AppTheme.cardBorder,
          borderRadius: BorderRadius.circular(999),
        ),
      ),
    );
  }

  Widget _heroMetric(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            color: Colors.white.withValues(alpha: 0.72),
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }

  Widget _specRow(String label, String value) {
    if (value.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 126,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppTheme.textMuted,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
