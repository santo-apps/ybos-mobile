import 'package:flutter_test/flutter_test.dart';
import 'package:ybos_mobile/core/rbac/rbac_policy.dart';
import 'package:ybos_mobile/models/rbac_matrix_model.dart';
import 'package:ybos_mobile/models/user_model.dart';

UserModel _user({required String role, String jobTitle = ''}) {
  return UserModel(
    id: 'u1',
    name: 'Test User',
    email: 'user@example.com',
    role: role,
    jobTitle: jobTitle,
  );
}

void main() {
  group('RbacPolicy canonical role resolution & module visibility', () {
    test('Regular Employee sees ONLY hr, projects, ai and self-service HR tabs', () {
      final emp = _user(role: 'Employee', jobTitle: 'Software Engineer');

      expect(RbacPolicy.isRegularEmployee(emp), isTrue);
      expect(
        RbacPolicy.allowedModules(emp),
        equals([RbacPolicy.modHr, RbacPolicy.modProjects, RbacPolicy.modAi]),
      );
      expect(RbacPolicy.canAccessModule(emp, RbacPolicy.modOverview), isFalse);
      expect(RbacPolicy.canAccessModule(emp, RbacPolicy.modFinance), isFalse);
      expect(RbacPolicy.canAccessModule(emp, RbacPolicy.modCrm), isFalse);
      expect(RbacPolicy.canAccessModule(emp, RbacPolicy.modSettings), isFalse);

      expect(
        RbacPolicy.allowedHrTabs(emp),
        equals([
          RbacPolicy.hrTabAttendanceShifts,
          RbacPolicy.hrTabLeaves,
          RbacPolicy.hrTabHolidays,
          RbacPolicy.hrTabPayslips,
          RbacPolicy.hrTabReimbursements,
          RbacPolicy.hrTabEss,
        ]),
      );
      expect(RbacPolicy.canApproveHrRequests(emp), isFalse);
      expect(RbacPolicy.canApproveReimbursementHr(emp), isFalse);
      expect(RbacPolicy.canSettleReimbursementFinance(emp), isFalse);
      expect(RbacPolicy.canViewAllFinancialTransactions(emp), isFalse);
      expect(RbacPolicy.canViewProjectFinancials(emp), isFalse);
      expect(RbacPolicy.canManageProjects(emp), isFalse);
    });

    test('HR Manager sees HR + Payroll + Stage 1 Reimbursement, NO Finance or Stage 2 settle', () {
      final hr = _user(role: 'HR Manager');

      expect(RbacPolicy.isHrRole(hr), isTrue);
      expect(RbacPolicy.isTopManagement(hr), isFalse);
      expect(
        RbacPolicy.allowedModules(hr),
        equals([
          RbacPolicy.modOverview,
          RbacPolicy.modHr,
          RbacPolicy.modProjects,
          RbacPolicy.modConfig,
          RbacPolicy.modReports,
          RbacPolicy.modAi,
        ]),
      );
      expect(RbacPolicy.canAccessModule(hr, RbacPolicy.modFinance), isFalse);
      expect(RbacPolicy.canViewAllFinancialTransactions(hr), isFalse);
      expect(RbacPolicy.canViewPayroll(hr), isTrue);
      expect(RbacPolicy.canApproveReimbursementHr(hr), isTrue);
      expect(RbacPolicy.canSettleReimbursementFinance(hr), isFalse);
      expect(RbacPolicy.allowedHrTabs(hr), equals(RbacPolicy.allHrTabs));
    });

    test('Finance Officer & Accountant see Finance + Stage 2 settle, NOT Stage 1 HR approve', () {
      final finance = _user(role: 'Finance Officer');
      final accountant = _user(role: 'Accountant');

      for (final user in [finance, accountant]) {
        expect(RbacPolicy.isAccountingRole(user), isTrue);
        expect(RbacPolicy.canAccessModule(user, RbacPolicy.modFinance), isTrue);
        expect(RbacPolicy.canViewAllFinancialTransactions(user), isTrue);
        expect(RbacPolicy.canApproveReimbursementHr(user), isFalse);
        expect(RbacPolicy.canSettleReimbursementFinance(user), isTrue);
        expect(RbacPolicy.allowedHrTabs(user), equals(RbacPolicy.accountingHrTabs));
      }
    });

    test('Owner and Executive Leadership have full approvals and visibility', () {
      final owner = _user(role: 'Owner');
      final exec = _user(role: 'Executive Leadership');

      expect(RbacPolicy.isTopManagement(owner), isTrue);
      expect(RbacPolicy.isAdmin(owner), isTrue);
      expect(RbacPolicy.canSwitchUsers(owner), isTrue);
      expect(RbacPolicy.canApproveReimbursementHr(owner), isTrue);
      expect(RbacPolicy.canSettleReimbursementFinance(owner), isTrue);
      expect(RbacPolicy.canViewAllFinancialTransactions(owner), isTrue);
      expect(RbacPolicy.canAccessModule(owner, RbacPolicy.modSettings), isTrue);

      expect(RbacPolicy.isTopManagement(exec), isTrue);
      expect(RbacPolicy.canApproveReimbursementHr(exec), isTrue);
      expect(RbacPolicy.canSettleReimbursementFinance(exec), isTrue);
      expect(RbacPolicy.canAccessModule(exec, RbacPolicy.modFinance), isTrue);
      expect(RbacPolicy.canAccessModule(exec, RbacPolicy.modVendors), isTrue);
    });

    test('Job titles elevate appropriately without misclassifying Sales Director or HR Director', () {
      final ceo = _user(role: 'Employee', jobTitle: 'Chief Executive Officer (CEO)');
      expect(RbacPolicy.isTopManagement(ceo), isTrue);

      final cfo = _user(role: 'Employee', jobTitle: 'CFO');
      expect(RbacPolicy.isTopManagement(cfo), isTrue);
      expect(RbacPolicy.isAccountingRole(cfo), isTrue);

      final hrDir = _user(role: 'Employee', jobTitle: 'HR Director');
      expect(RbacPolicy.isHrRole(hrDir), isTrue);
      expect(RbacPolicy.isTopManagement(hrDir), isFalse);
      expect(RbacPolicy.canSettleReimbursementFinance(hrDir), isFalse);

      final salesDir = _user(role: 'Sales Director', jobTitle: 'Sales Director');
      expect(RbacPolicy.resolveCanonicalRole(salesDir), equals(RbacPolicy.roleSalesDirector));
      expect(RbacPolicy.canAccessModule(salesDir, RbacPolicy.modCrm), isTrue);
      expect(RbacPolicy.canAccessModule(salesDir, RbacPolicy.modFinance), isFalse);

      final scrum = _user(role: 'Employee', jobTitle: 'Scrum Master');
      expect(RbacPolicy.resolveCanonicalRole(scrum), equals(RbacPolicy.roleProjectLead));
      expect(RbacPolicy.canManageProjects(scrum), isTrue);
    });

    test('RBAC matrix parsing & enforcement works while preserving Employee restrictions', () {
      final matrix = RbacMatrixModel.fromJson({
        'Employee-Read': {'Finance': true, 'HR': true, 'Projects': true},
        'Project Lead-Read': {'Assets': false, 'Projects': true},
      });

      final emp = _user(role: 'Employee');
      // Even if matrix mistakenly had Finance=true, Employee policy blocks it
      expect(
        RbacPolicy.canAccessModule(emp, RbacPolicy.modFinance, matrix: matrix),
        isFalse,
      );

      final lead = _user(role: 'Project Lead');
      expect(
        RbacPolicy.canAccessModule(lead, RbacPolicy.modAssets, matrix: matrix),
        isFalse,
      );
      expect(
        RbacPolicy.canAccessModule(lead, RbacPolicy.modProjects, matrix: matrix),
        isTrue,
      );
    });
  });
}
