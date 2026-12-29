import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ybos_mobile/core/network/api_client.dart';
import 'package:ybos_mobile/core/services/payslip_pdf_service.dart';
import 'package:ybos_mobile/core/storage/secure_storage.dart';
import 'package:ybos_mobile/models/org_profile_model.dart';
import 'package:ybos_mobile/models/payslip_model.dart';
import 'package:ybos_mobile/models/task_model.dart';
import 'package:ybos_mobile/providers/assets_provider.dart';
import 'package:ybos_mobile/providers/auth_provider.dart';
import 'package:ybos_mobile/providers/crm_sales_provider.dart';
import 'package:ybos_mobile/providers/finance_provider.dart';
import 'package:ybos_mobile/providers/hrms_provider.dart';
import 'package:ybos_mobile/providers/notification_provider.dart';
import 'package:ybos_mobile/providers/procurement_provider.dart';
import 'package:ybos_mobile/providers/projects_provider.dart';
import 'package:ybos_mobile/providers/reimbursement_provider.dart';

class InMemoryStorage implements KeyValueStorage {
  final Map<String, String> _store = {};

  @override
  Future<void> delete(String key) async => _store.remove(key);

  @override
  Future<void> deleteAll() async => _store.clear();

  @override
  Future<String?> read(String key) async => _store[key];

  @override
  Future<void> write(String key, String value) async => _store[key] = value;
}

void main() {
  group('ApiClient & Providers security and state scoping', () {
    test('Attaches Bearer token, handles 401 by clearing session, and maps 403', () async {
      String? capturedAuthHeader;
      String? capturedContentType;

      final mockHttp = MockClient((request) async {
        if (request.url.path == '/api/rbac/matrix') {
          return http.Response(jsonEncode({}), 200);
        }
        if (request.url.path == '/api/org/profile') {
          return http.Response(jsonEncode({'name': 'Yaandu Corp', 'currency': 'USD'}), 200);
        }
        if (request.url.path == '/api/auth/login') {
          return http.Response(
            jsonEncode({
              'success': true,
              'token': 'jwt-secret-token',
              'expiresAt': '2030-01-01T00:00:00Z',
              'user': {
                'id': 'emp-1',
                'name': 'Priya',
                'email': 'priya@yaandu.test',
                'role': 'Employee',
              },
            }),
            200,
          );
        }
        if (request.url.path == '/api/notifications') {
          capturedAuthHeader = request.headers['Authorization'];
          capturedContentType = request.headers['Content-Type'];
          return http.Response(
            jsonEncode([
              {'id': 'n1', 'title': 'Task Assigned', 'message': 'New task', 'read': false},
            ]),
            200,
          );
        }
        if (request.url.path == '/api/customers/summary') {
          return http.Response(jsonEncode({'error': 'Role not allowed'}), 403);
        }
        if (request.url.path == '/api/projects/list') {
          return http.Response(jsonEncode({'error': 'Token expired'}), 401);
        }
        return http.Response('{}', 200);
      });

      final storage = SecureStorageService(storage: InMemoryStorage());
      final api = ApiClient(httpClient: mockHttp);
      final auth = AuthProvider(apiClient: api, storage: storage);

      final loggedIn = await auth.login(
        email: 'priya@yaandu.test',
        password: 'password123',
      );
      expect(loggedIn, isTrue);
      expect(auth.isAuthenticated, isTrue);
      expect(await storage.getToken(), equals('jwt-secret-token'));

      final notifs = NotificationProvider(api)..syncAuth(auth);
      await notifs.fetchNotifications();
      expect(capturedAuthHeader, equals('Bearer jwt-secret-token'));
      expect(capturedContentType, equals('application/json'));
      expect(notifs.unreadCount, equals(1));

      // 403 throws ForbiddenException without clearing session
      await expectLater(
        () => api.get('/api/customers/summary'),
        throwsA(isA<ForbiddenException>()),
      );
      expect(auth.isAuthenticated, isTrue);

      // 401 clears storage and logs out user
      await expectLater(
        () => api.get('/api/projects/list'),
        throwsA(isA<UnauthorizedException>()),
      );
      expect(auth.isAuthenticated, isFalse);
      expect(await storage.getToken(), isNull);

      // Syncing auth automatically clears cached notifications
      notifs.syncAuth(auth);
      expect(notifs.notifications, isEmpty);
    });

    test('Employee task update sends ONLY allowed fields and blocks unassigned tasks', () async {
      Map<String, dynamic>? capturedTaskBody;

      final mockHttp = MockClient((request) async {
        if (request.url.path == '/api/auth/login') {
          return http.Response(
            jsonEncode({
              'success': true,
              'token': 'tok-emp',
              'user': {
                'id': 'emp-42',
                'name': 'Dev User',
                'email': 'dev@yaandu.test',
                'role': 'Employee',
              },
            }),
            200,
          );
        }
        if (request.url.path == '/api/projects/tasks/t1' && request.method == 'PUT') {
          capturedTaskBody = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response(jsonEncode({'success': true}), 200);
        }
        if (request.url.path == '/api/projects/tasks') {
          return http.Response(jsonEncode([]), 200);
        }
        return http.Response('{}', 200);
      });

      final api = ApiClient(httpClient: mockHttp);
      final auth = AuthProvider(
        apiClient: api,
        storage: SecureStorageService(storage: InMemoryStorage()),
      );
      await auth.login(email: 'dev@yaandu.test', password: 'pw');

      final projects = ProjectsProvider(api)..syncAuth(auth);

      final assignedTask = const TaskModel(
        id: 't1',
        title: 'Build feature',
        assigneeId: 'emp-42',
      );
      final ok = await projects.updateTask(assignedTask, {
        'status': 'in_progress',
        'progress': 60,
        'loggedHours': 3.5,
        'title': 'SHOULD_BE_STRIPPED',
        'assigneeId': 'someone-else',
      });
      expect(ok, isTrue);
      expect(capturedTaskBody, isNotNull);
      expect(capturedTaskBody!.keys.toSet(), equals({'status', 'progress', 'loggedHours'}));
      expect(capturedTaskBody!.containsKey('title'), isFalse);
      expect(capturedTaskBody!.containsKey('assigneeId'), isFalse);

      final unassignedTask = const TaskModel(
        id: 't2',
        title: 'Other task',
        assigneeId: 'other-user',
      );
      final blocked = await projects.updateTask(unassignedTask, {'status': 'done'});
      expect(blocked, isFalse);
      expect(projects.isForbidden, isTrue);
    });

    test('HR Manager blocked from FinanceProvider and Stage 2 Reimbursement settle', () async {
      final mockHttp = MockClient((request) async {
        if (request.url.path == '/api/auth/login') {
          return http.Response(
            jsonEncode({
              'success': true,
              'token': 'tok-hr',
              'user': {
                'id': 'hr-1',
                'name': 'HR Lead',
                'email': 'hr@yaandu.test',
                'role': 'HR Manager',
              },
            }),
            200,
          );
        }
        return http.Response('{}', 200);
      });

      final api = ApiClient(httpClient: mockHttp);
      final auth = AuthProvider(
        apiClient: api,
        storage: SecureStorageService(storage: InMemoryStorage()),
      );
      await auth.login(email: 'hr@yaandu.test', password: 'pw');

      final finance = FinanceProvider(api)..syncAuth(auth);
      await finance.fetchAllFinance();
      expect(finance.isForbidden, isTrue);
      expect(finance.invoices, isEmpty);

      final reim = ReimbursementProvider(api)..syncAuth(auth);
      final settled = await reim.financeSettle('claim-1');
      expect(settled, isFalse);
      expect(reim.isForbidden, isTrue);
    });

    test('AssetsProvider loads /api/assets, computes summaries, and filters/sorts accurately', () async {
      final mockHttp = MockClient((request) async {
        if (request.url.path == '/api/assets') {
          return http.Response(
            jsonEncode([
              {
                'id': 'a1',
                'name': 'MacBook Pro 16',
                'assetTag': 'AST-001',
                'category': 'Laptop',
                'status': 'assigned',
                'location': 'Bengaluru',
                'custodianName': 'Aarav',
                'purchaseValue': 240000,
                'currentValue': 180000,
                'purchaseDate': '2025-05-01',
              },
              {
                'id': 'a2',
                'name': 'Dell UltraSharp 27',
                'assetTag': 'AST-002',
                'category': 'Monitor',
                'status': 'available',
                'location': 'Mumbai',
                'purchaseValue': 50000,
                'currentValue': 45000,
                'purchaseDate': '2026-01-10',
              },
              {
                'id': 'a3',
                'name': 'ThinkPad X1',
                'assetTag': 'AST-003',
                'category': 'Laptop',
                'status': 'in_maintenance',
                'location': 'Bengaluru',
                'purchaseValue': 160000,
                'currentValue': 120000,
                'purchaseDate': '2024-09-15',
              },
            ]),
            200,
          );
        }
        return http.Response(jsonEncode([]), 200);
      });

      final api = ApiClient(httpClient: mockHttp);
      final procurement = ProcurementProvider(api);
      final assets = AssetsProvider(api)..linkProcurement(procurement);

      await assets.fetchAllAssets();

      expect(assets.totalAssetsCount, equals(3));
      expect(assets.assignedAssetsCount, equals(1));
      expect(assets.availableAssetsCount, equals(1));
      expect(assets.inMaintenanceCount, equals(1));
      expect(assets.totalPurchaseValue, equals(450000));
      expect(assets.totalBookValue, equals(345000));
      expect(assets.totalDepreciationValue, equals(105000));

      // Filter by category + location
      final bengaluruLaptops = assets.filterAndSortAssets(
        categoryFilter: 'Laptop',
        locationFilter: 'Bengaluru',
        sortBy: AssetSortField.valueHighToLow,
      );
      expect(bengaluruLaptops.length, equals(2));
      expect(bengaluruLaptops.first.name, equals('MacBook Pro 16'));

      // Search by tag
      final byTag = assets.filterAndSortAssets(query: 'AST-002');
      expect(byTag.length, equals(1));
      expect(byTag.first.name, equals('Dell UltraSharp 27'));

      // Sort newest first
      final newestFirst = assets.filterAndSortAssets(
        sortBy: AssetSortField.purchaseDateNewest,
      );
      expect(newestFirst.first.id, equals('a2'));
    });

    test('HrmsProvider & ReimbursementProvider compute live summaries and filter/sort accurately', () async {
      final mockHttp = MockClient((request) async {
        if (request.url.path == '/api/hr/employees') {
          return http.Response(
            jsonEncode([
              {
                'id': 'e1',
                'name': 'Zara Nair',
                'department': 'Engineering',
                'location': 'Bengaluru',
                'status': 'active',
                'joinDate': '2025-02-01',
              },
              {
                'id': 'e2',
                'name': 'Kabir Mehta',
                'department': 'Finance',
                'location': 'Mumbai',
                'status': 'active',
                'joinDate': '2026-01-15',
              },
            ]),
            200,
          );
        }
        if (request.url.path == '/api/hr/leaves') {
          return http.Response(
            jsonEncode([
              {
                'id': 'l1',
                'employeeName': 'Zara Nair',
                'leaveType': 'Sick Leave',
                'startDate': '2026-03-10',
                'endDate': '2026-03-11',
                'days': 2,
                'approvalStatus': 'pending_approval',
              },
              {
                'id': 'l2',
                'employeeName': 'Kabir Mehta',
                'leaveType': 'Annual Leave',
                'startDate': '2026-04-01',
                'endDate': '2026-04-05',
                'days': 5,
                'approvalStatus': 'approved',
              },
            ]),
            200,
          );
        }
        if (request.url.path == '/api/reimbursements') {
          return http.Response(
            jsonEncode([
              {
                'id': 'r1',
                'merchant': 'IndiGo',
                'category': 'Travel',
                'amount': 8500,
                'status': 'pending_hr',
                'expenseDate': '2026-04-01',
              },
              {
                'id': 'r2',
                'merchant': 'AWS',
                'category': 'Cloud',
                'amount': 12000,
                'status': 'hr_approved',
                'expenseDate': '2026-04-05',
              },
              {
                'id': 'r3',
                'merchant': 'Uber',
                'category': 'Travel',
                'amount': 1500,
                'status': 'settled',
                'expenseDate': '2026-03-20',
              },
            ]),
            200,
          );
        }
        return http.Response(jsonEncode([]), 200);
      });

      final api = ApiClient(httpClient: mockHttp);
      final hrms = HrmsProvider(api);
      final reim = ReimbursementProvider(api);

      await hrms.fetchEmployees();
      await hrms.fetchLeaves();
      await reim.fetchClaims();

      expect(hrms.activeEmployeesCount, equals(2));
      expect(hrms.pendingLeavesCount, equals(1));
      expect(hrms.approvedLeavesCount, equals(1));

      final engEmployees = hrms.filterAndSortEmployees(
        departmentFilter: 'Engineering',
      );
      expect(engEmployees.length, equals(1));
      expect(engEmployees.first.name, equals('Zara Nair'));

      final pendingLeaves = hrms.filterAndSortLeaves(statusFilter: 'pending');
      expect(pendingLeaves.length, equals(1));
      expect(pendingLeaves.first.id, equals('l1'));

      expect(reim.totalClaimedAmount, equals(22000));
      expect(reim.pendingHrAmount, equals(8500));
      expect(reim.awaitingFinanceAmount, equals(12000));
      expect(reim.settledAmount, equals(1500));

      final travelClaims = reim.filterAndSortClaims(
        categoryFilter: 'Travel',
        sortBy: ReimbursementSortField.amountHighToLow,
      );
      expect(travelClaims.length, equals(2));
      expect(travelClaims.first.merchant, equals('IndiGo'));
    });

    test('FinanceProvider computes live summaries and filters/sorts invoices, bills, and expenses', () async {
      final mockHttp = MockClient((request) async {
        if (request.url.path == '/api/auth/login') {
          return http.Response(
            jsonEncode({
              'success': true,
              'token': 'fin-tok',
              'user': {
                'id': 'f1',
                'name': 'Finance Lead',
                'email': 'fin@yaandu.test',
                'role': 'Finance Officer',
              },
            }),
            200,
          );
        }
        if (request.url.path == '/api/finance/invoices') {
          return http.Response(
            jsonEncode([
              {
                'id': 'inv1',
                'invoiceNumber': 'INV-101',
                'customerName': 'Acme Corp',
                'total': 50000,
                'status': 'paid',
                'issueDate': '2026-03-01',
                'dueDate': '2026-03-31',
              },
              {
                'id': 'inv2',
                'invoiceNumber': 'INV-102',
                'customerName': 'Zenith Labs',
                'total': 80000,
                'status': 'overdue',
                'issueDate': '2026-02-01',
                'dueDate': '2026-02-28',
              },
            ]),
            200,
          );
        }
        if (request.url.path == '/api/finance/vendor-bills') {
          return http.Response(
            jsonEncode([
              {
                'id': 'b1',
                'billNumber': 'BILL-01',
                'vendorName': 'CloudCorp',
                'amount': 30000,
                'status': 'unpaid',
                'billDate': '2026-03-10',
                'dueDate': '2026-04-10',
              },
            ]),
            200,
          );
        }
        if (request.url.path == '/api/finance/expenses') {
          return http.Response(
            jsonEncode([
              {
                'id': 'ex1',
                'title': 'Office Lease',
                'category': 'Facilities',
                'amount': 40000,
                'status': 'pending',
                'date': '2026-03-05',
              },
              {
                'id': 'ex2',
                'title': 'Team Software',
                'category': 'IT',
                'amount': 10000,
                'status': 'approved',
                'date': '2026-03-12',
              },
            ]),
            200,
          );
        }
        if (request.url.path == '/api/finance/budgets') {
          return http.Response(
            jsonEncode([
              {
                'id': 'bg1',
                'name': 'FY26 Ops',
                'allocated': 200000,
                'spent': 100000,
                'period': 'FY26',
              },
            ]),
            200,
          );
        }
        return http.Response(jsonEncode([]), 200);
      });

      final api = ApiClient(httpClient: mockHttp);
      final auth = AuthProvider(
        apiClient: api,
        storage: SecureStorageService(storage: InMemoryStorage()),
      );
      await auth.login(email: 'fin@yaandu.test', password: 'pw');

      final finance = FinanceProvider(api)..syncAuth(auth);
      await finance.fetchAllFinance();

      expect(finance.totalInvoicedAmount, equals(130000));
      expect(finance.paidInvoicesAmount, equals(50000));
      expect(finance.pendingInvoicesAmount, equals(80000));
      expect(finance.overdueInvoicesCount, equals(1));
      expect(finance.unpaidVendorBillsAmount, equals(30000));
      expect(finance.netPosition, equals(100000));
      expect(finance.totalExpensesAmount, equals(50000));
      expect(finance.pendingExpensesCount, equals(1));
      expect(finance.overallBudgetUtilization, equals(0.5));

      final highInvoices = finance.filterAndSortInvoices(
        sortBy: InvoiceSortField.amountHighToLow,
      );
      expect(highInvoices.first.invoiceNumber, equals('INV-102'));

      final itExpenses = finance.filterAndSortExpenses(
        categoryFilter: 'IT',
      );
      expect(itExpenses.length, equals(1));
      expect(itExpenses.first.title, equals('Team Software'));
    });

    test('CrmSalesProvider computes pipeline/sales summaries and filters/sorts accurately', () async {
      final mockHttp = MockClient((request) async {
        if (request.url.path == '/api/crm/leads') {
          return http.Response(
            jsonEncode([
              {
                'id': 'ld1',
                'name': 'Rohan Verma',
                'company': 'Apex Tech',
                'stage': 'won',
                'source': 'Referral',
                'value': 150000,
              },
              {
                'id': 'ld2',
                'name': 'Meera Shah',
                'company': 'Orbit Retail',
                'stage': 'qualified',
                'source': 'Inbound',
                'value': 250000,
              },
            ]),
            200,
          );
        }
        if (request.url.path == '/api/sales/quotations') {
          return http.Response(
            jsonEncode([
              {
                'id': 'q1',
                'quoteNumber': 'QT-001',
                'customerName': 'Orbit Retail',
                'total': 180000,
                'status': 'sent',
                'validUntil': '2026-05-01',
              },
            ]),
            200,
          );
        }
        if (request.url.path == '/api/sales/orders') {
          return http.Response(
            jsonEncode([
              {
                'id': 'o1',
                'orderNumber': 'SO-101',
                'customerName': 'Apex Tech',
                'total': 150000,
                'status': 'confirmed',
                'orderDate': '2026-04-10',
              },
            ]),
            200,
          );
        }
        return http.Response(jsonEncode([]), 200);
      });

      final api = ApiClient(httpClient: mockHttp);
      final crm = CrmSalesProvider(api);

      await crm.fetchLeads();
      await crm.fetchSalesAll();

      expect(crm.totalPipelineValue, equals(400000));
      expect(crm.wonLeadsCount, equals(1));
      expect(crm.wonPipelineValue, equals(150000));
      expect(crm.winRate, equals(0.5));
      expect(crm.totalQuotationsValue, equals(180000));
      expect(crm.totalOrdersValue, equals(150000));

      final sortedLeads = crm.filterAndSortLeads(
        sortBy: LeadSortField.valueHighToLow,
      );
      expect(sortedLeads.first.company, equals('Orbit Retail'));

      final referralLeads = crm.filterAndSortLeads(sourceFilter: 'Referral');
      expect(referralLeads.length, equals(1));
      expect(referralLeads.first.name, equals('Rohan Verma'));
    });

    test('ProcurementProvider computes live summaries and filters/sorts vendors, PRs, and POs', () async {
      final mockHttp = MockClient((request) async {
        if (request.url.path == '/api/procurement/vendors') {
          return http.Response(
            jsonEncode([
              {
                'id': 'v1',
                'name': 'Nova Hardware',
                'category': 'IT Hardware',
                'status': 'active',
                'rating': 4.8,
              },
              {
                'id': 'v2',
                'name': 'Delta Logistics',
                'category': 'Logistics',
                'status': 'active',
                'rating': 4.2,
              },
            ]),
            200,
          );
        }
        if (request.url.path == '/api/procurement/prs') {
          return http.Response(
            jsonEncode([
              {
                'id': 'pr1',
                'prNumber': 'PR-101',
                'title': 'Workstations',
                'estimatedAmount': 300000,
                'status': 'pending',
                'createdAt': '2026-04-01',
              },
            ]),
            200,
          );
        }
        if (request.url.path == '/api/procurement/pos') {
          return http.Response(
            jsonEncode([
              {
                'id': 'po1',
                'poNumber': 'PO-201',
                'vendorName': 'Nova Hardware',
                'total': 280000,
                'status': 'open',
                'orderDate': '2026-04-02',
              },
              {
                'id': 'po2',
                'poNumber': 'PO-202',
                'vendorName': 'Delta Logistics',
                'total': 45000,
                'status': 'received',
                'orderDate': '2026-03-20',
              },
            ]),
            200,
          );
        }
        return http.Response(jsonEncode([]), 200);
      });

      final api = ApiClient(httpClient: mockHttp);
      final proc = ProcurementProvider(api);
      await proc.fetchAllProcurement();

      expect(proc.activeVendorsCount, equals(2));
      expect(proc.averageVendorRating, closeTo(4.5, 0.01));
      expect(proc.totalPrEstimatedValue, equals(300000));
      expect(proc.pendingPrsCount, equals(1));
      expect(proc.totalPoSpendValue, equals(325000));
      expect(proc.openPosCount, equals(1));
      expect(proc.receivedPosCount, equals(1));

      final topRated = proc.filterAndSortVendors(
        sortBy: VendorSortField.ratingHighToLow,
      );
      expect(topRated.first.name, equals('Nova Hardware'));

      final openPos = proc.filterAndSortPos(statusFilter: 'open');
      expect(openPos.length, equals(1));
      expect(openPos.first.poNumber, equals('PO-201'));
    });

    test('ProjectsProvider computes live summaries and filters/sorts projects and tasks', () async {
      final mockHttp = MockClient((request) async {
        if (request.url.path == '/api/projects/list') {
          return http.Response(
            jsonEncode([
              {
                'id': 'p1',
                'name': 'ERP Rollout',
                'status': 'active',
                'progress': 80,
                'budget': 500000,
                'spent': 350000,
                'endDate': '2026-08-01',
              },
              {
                'id': 'p2',
                'name': 'Mobile App',
                'status': 'active',
                'progress': 40,
                'budget': 300000,
                'spent': 100000,
                'endDate': '2026-06-01',
              },
            ]),
            200,
          );
        }
        if (request.url.path == '/api/projects/tasks') {
          return http.Response(
            jsonEncode([
              {
                'id': 't1',
                'title': 'API Auth',
                'status': 'done',
                'priority': 'high',
                'progress': 100,
                'dueDate': '2026-04-10',
              },
              {
                'id': 't2',
                'title': 'UI Polish',
                'status': 'in_progress',
                'priority': 'critical',
                'progress': 50,
                'dueDate': '2026-04-05',
              },
            ]),
            200,
          );
        }
        if (request.url.path == '/api/projects/timelogs') {
          return http.Response(
            jsonEncode([
              {'id': 'tl1', 'hours': 6.5, 'description': 'Coding'},
              {'id': 'tl2', 'hours': 3.5, 'description': 'Review'},
            ]),
            200,
          );
        }
        return http.Response(jsonEncode([]), 200);
      });

      final api = ApiClient(httpClient: mockHttp);
      final projects = ProjectsProvider(api);
      await projects.fetchProjects();
      await projects.fetchTasks();
      await projects.fetchTimeLogs();

      expect(projects.activeProjectsCount, equals(2));
      expect(projects.averageProjectProgress, equals(60));
      expect(projects.totalProjectsBudget, equals(800000));
      expect(projects.completedTasksCount, equals(1));
      expect(projects.inProgressTasksCount, equals(1));
      expect(projects.totalLoggedHours, equals(10.0));

      final byProgress = projects.filterAndSortProjects(
        sortBy: ProjectSortField.progressHighToLow,
      );
      expect(byProgress.first.name, equals('ERP Rollout'));

      final byPriority = projects.filterAndSortTasks(
        sortBy: TaskSortField.priorityHighToLow,
      );
      expect(byPriority.first.title, equals('UI Polish'));
    });

    test('PayslipPdfService generates a valid PDF document and safe filename', () async {
      const payslip = PayslipModel(
        id: 'ps1',
        employeeName: 'Ananya Rao',
        employeeCode: 'EMP-019',
        department: 'Engineering',
        designation: 'Senior Engineer',
        period: 'March 2026',
        basicSalary: 60000,
        hra: 20000,
        allowances: 10000,
        grossPay: 90000,
        tax: 8000,
        pf: 3600,
        deductions: 11600,
        netPay: 78400,
        currency: 'INR',
        status: 'paid',
        paidDate: '2026-03-31',
      );
      const org = OrgProfileModel(
        name: 'Yaandu Business OS Technologies Inc.',
        currency: 'INR',
        currencySymbol: '₹',
        address: '100 Market Street, San Francisco, CA',
      );

      final filename = PayslipPdfService.buildFileName(payslip);
      expect(filename, equals('Payslip_Ananya_Rao_March_2026.pdf'));

      final bytes = await PayslipPdfService.buildPayslipPdf(
        payslip: payslip,
        orgProfile: org,
      );
      expect(bytes.length, greaterThan(500));
      // Valid PDF magic header %PDF-
      expect(String.fromCharCodes(bytes.take(5)), equals('%PDF-'));
    });
  });
}
