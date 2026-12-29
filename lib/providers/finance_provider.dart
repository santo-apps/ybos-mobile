import '../core/network/api_client.dart';
import '../models/finance_models.dart';
import 'base_provider.dart';

enum InvoiceSortField {
  dateNewest,
  dateOldest,
  amountHighToLow,
  amountLowToHigh,
  dueDateSoonest,
  customerAsc,
}

enum VendorBillSortField {
  dateNewest,
  dateOldest,
  amountHighToLow,
  amountLowToHigh,
  dueDateSoonest,
  vendorAsc,
}

enum ExpenseSortField {
  dateNewest,
  dateOldest,
  amountHighToLow,
  amountLowToHigh,
  categoryAsc,
}

class FinanceProvider extends BaseDomainProvider {
  FinanceProvider(super.apiClient);

  List<InvoiceModel> _invoices = const [];
  List<ExpenseModel> _expenses = const [];
  List<BudgetModel> _budgets = const [];
  List<BudgetModel> _departmentBudgets = const [];
  List<BudgetModel> _projectBudgets = const [];
  List<VendorBillModel> _vendorBills = const [];
  List<Map<String, dynamic>> _payments = const [];
  List<Map<String, dynamic>> _budgetAlerts = const [];

  List<InvoiceModel> get invoices => _invoices;
  List<ExpenseModel> get expenses => _expenses;
  List<BudgetModel> get budgets => _budgets;
  List<BudgetModel> get departmentBudgets => _departmentBudgets;
  List<BudgetModel> get projectBudgets => _projectBudgets;
  List<VendorBillModel> get vendorBills => _vendorBills;
  List<Map<String, dynamic>> get payments => _payments;
  List<Map<String, dynamic>> get budgetAlerts => _budgetAlerts;

  bool get _isAuthorized => auth?.canViewAllFinancialTransactions == true;

  // --- Computed Live Financial Summaries (strictly from real API records) ---
  double get totalInvoicedAmount =>
      _invoices.fold<double>(0, (sum, i) => sum + i.total);

  double get paidInvoicesAmount => _invoices
      .where((i) => i.status.toLowerCase() == 'paid')
      .fold<double>(0, (sum, i) => sum + i.total);

  double get pendingInvoicesAmount => _invoices
      .where((i) => i.status.toLowerCase() != 'paid' && !i.status.toLowerCase().contains('cancel'))
      .fold<double>(0, (sum, i) => sum + i.total);

  int get overdueInvoicesCount => _invoices
      .where((i) => i.status.toLowerCase().contains('overdue'))
      .length;

  double get totalVendorBillsAmount =>
      _vendorBills.fold<double>(0, (sum, b) => sum + b.amount);

  double get paidVendorBillsAmount => _vendorBills
      .where((b) => b.status.toLowerCase() == 'paid')
      .fold<double>(0, (sum, b) => sum + b.amount);

  double get unpaidVendorBillsAmount => _vendorBills
      .where((b) => b.status.toLowerCase() != 'paid' && !b.status.toLowerCase().contains('cancel'))
      .fold<double>(0, (sum, b) => sum + b.amount);

  int get unpaidVendorBillsCount => _vendorBills
      .where((b) => b.status.toLowerCase() != 'paid' && !b.status.toLowerCase().contains('cancel'))
      .length;

  double get totalExpensesAmount =>
      _expenses.fold<double>(0, (sum, e) => sum + e.amount);

  int get pendingExpensesCount => _expenses
      .where((e) => e.status.toLowerCase().contains('pending'))
      .length;

  double get pendingExpensesAmount => _expenses
      .where((e) => e.status.toLowerCase().contains('pending'))
      .fold<double>(0, (sum, e) => sum + e.amount);

  double get approvedExpensesAmount => _expenses
      .where((e) {
        final s = e.status.toLowerCase();
        return !s.contains('pending') &&
            (s.contains('approv') || s.contains('reimburs') || s == 'paid');
      })
      .fold<double>(0, (sum, e) => sum + e.amount);

  List<BudgetModel> get allBudgets => [
        ..._budgets,
        ..._departmentBudgets,
        ..._projectBudgets,
      ];

  double get totalBudgetAllocated =>
      _budgets.fold<double>(0, (sum, b) => sum + b.allocated);

  double get totalBudgetSpent =>
      _budgets.fold<double>(0, (sum, b) => sum + b.spent);

  double get overallBudgetUtilization => totalBudgetAllocated <= 0
      ? 0.0
      : (totalBudgetSpent / totalBudgetAllocated).clamp(0.0, 1.0);

  double get netPosition => totalInvoicedAmount - totalVendorBillsAmount;

  List<String> get uniqueInvoiceStatuses {
    final set = <String>{};
    for (final i in _invoices) {
      if (i.status.trim().isNotEmpty) set.add(i.status.trim());
    }
    return set.toList()..sort();
  }

  List<String> get uniqueBillStatuses {
    final set = <String>{};
    for (final b in _vendorBills) {
      if (b.status.trim().isNotEmpty) set.add(b.status.trim());
    }
    return set.toList()..sort();
  }

  List<String> get uniqueExpenseStatuses {
    final set = <String>{};
    for (final e in _expenses) {
      if (e.status.trim().isNotEmpty) set.add(e.status.trim());
    }
    return set.toList()..sort();
  }

  List<String> get uniqueExpenseCategories {
    final set = <String>{};
    for (final e in _expenses) {
      if (e.category.trim().isNotEmpty) set.add(e.category.trim());
    }
    return set.toList()..sort();
  }

  // --- Search, Filter & Sort Engines ---
  List<InvoiceModel> filterAndSortInvoices({
    String query = '',
    String? statusFilter,
    InvoiceSortField sortBy = InvoiceSortField.dateNewest,
  }) {
    final q = query.trim().toLowerCase();
    final list = _invoices.where((inv) {
      if (statusFilter != null &&
          statusFilter.isNotEmpty &&
          inv.status.toLowerCase() != statusFilter.toLowerCase()) {
        return false;
      }
      if (q.isNotEmpty) {
        final haystack = [
          inv.invoiceNumber,
          inv.customerName,
          inv.status,
          inv.issueDate,
          inv.dueDate,
        ].join(' ').toLowerCase();
        if (!haystack.contains(q)) return false;
      }
      return true;
    }).toList();

    list.sort((a, b) {
      return switch (sortBy) {
        InvoiceSortField.dateNewest => b.issueDate.compareTo(a.issueDate),
        InvoiceSortField.dateOldest => a.issueDate.compareTo(b.issueDate),
        InvoiceSortField.amountHighToLow => b.total.compareTo(a.total),
        InvoiceSortField.amountLowToHigh => a.total.compareTo(b.total),
        InvoiceSortField.dueDateSoonest => a.dueDate.compareTo(b.dueDate),
        InvoiceSortField.customerAsc =>
          a.customerName.toLowerCase().compareTo(b.customerName.toLowerCase()),
      };
    });
    return list;
  }

  List<VendorBillModel> filterAndSortVendorBills({
    String query = '',
    String? statusFilter,
    VendorBillSortField sortBy = VendorBillSortField.dateNewest,
  }) {
    final q = query.trim().toLowerCase();
    final list = _vendorBills.where((bill) {
      if (statusFilter != null &&
          statusFilter.isNotEmpty &&
          bill.status.toLowerCase() != statusFilter.toLowerCase()) {
        return false;
      }
      if (q.isNotEmpty) {
        final haystack = [
          bill.billNumber,
          bill.vendorName,
          bill.status,
          bill.billDate,
          bill.dueDate,
        ].join(' ').toLowerCase();
        if (!haystack.contains(q)) return false;
      }
      return true;
    }).toList();

    list.sort((a, b) {
      return switch (sortBy) {
        VendorBillSortField.dateNewest => b.billDate.compareTo(a.billDate),
        VendorBillSortField.dateOldest => a.billDate.compareTo(b.billDate),
        VendorBillSortField.amountHighToLow => b.amount.compareTo(a.amount),
        VendorBillSortField.amountLowToHigh => a.amount.compareTo(b.amount),
        VendorBillSortField.dueDateSoonest => a.dueDate.compareTo(b.dueDate),
        VendorBillSortField.vendorAsc =>
          a.vendorName.toLowerCase().compareTo(b.vendorName.toLowerCase()),
      };
    });
    return list;
  }

  List<ExpenseModel> filterAndSortExpenses({
    String query = '',
    String? statusFilter,
    String? categoryFilter,
    ExpenseSortField sortBy = ExpenseSortField.dateNewest,
  }) {
    final q = query.trim().toLowerCase();
    final list = _expenses.where((ex) {
      if (statusFilter != null &&
          statusFilter.isNotEmpty &&
          ex.status.toLowerCase() != statusFilter.toLowerCase()) {
        return false;
      }
      if (categoryFilter != null &&
          categoryFilter.isNotEmpty &&
          ex.category.toLowerCase() != categoryFilter.toLowerCase()) {
        return false;
      }
      if (q.isNotEmpty) {
        final haystack = [
          ex.title,
          ex.category,
          ex.merchant,
          ex.department,
          ex.submittedBy,
          ex.status,
          ex.date,
        ].join(' ').toLowerCase();
        if (!haystack.contains(q)) return false;
      }
      return true;
    }).toList();

    list.sort((a, b) {
      return switch (sortBy) {
        ExpenseSortField.dateNewest => b.date.compareTo(a.date),
        ExpenseSortField.dateOldest => a.date.compareTo(b.date),
        ExpenseSortField.amountHighToLow => b.amount.compareTo(a.amount),
        ExpenseSortField.amountLowToHigh => a.amount.compareTo(b.amount),
        ExpenseSortField.categoryAsc =>
          a.category.toLowerCase().compareTo(b.category.toLowerCase()),
      };
    });
    return list;
  }

  @override
  void resetState() {
    _invoices = const [];
    _expenses = const [];
    _budgets = const [];
    _departmentBudgets = const [];
    _projectBudgets = const [];
    _vendorBills = const [];
    _payments = const [];
    _budgetAlerts = const [];
  }

  bool _guardAccess() {
    if (!_isAuthorized) {
      setError(ForbiddenException(
        message:
            'Access Restricted: Financial transactions are visible only to Top Management and Accounting roles.',
      ));
      return false;
    }
    return true;
  }

  Future<void> fetchAllFinance() async {
    if (!_guardAccess()) return;
    await runSafe(() async {
      final results = await Future.wait([
        apiClient.get('/api/finance/invoices').catchError((_) => null),
        apiClient.get('/api/finance/expenses').catchError((_) => null),
        apiClient.get('/api/finance/budgets').catchError((_) => null),
        apiClient.get('/api/finance/vendor-bills').catchError((_) => null),
        apiClient.get('/api/finance/payments').catchError((_) => null),
        apiClient.get('/api/finance/department-budgets').catchError((_) => null),
        apiClient.get('/api/finance/project-budgets').catchError((_) => null),
        apiClient
            .get('/api/finance/project-budget-alerts')
            .catchError((_) => null),
      ]);
      _invoices = ApiClient.extractList(results[0], preferredKeys: ['invoices'])
          .map(InvoiceModel.fromJson)
          .toList();
      _expenses = ApiClient.extractList(results[1], preferredKeys: ['expenses'])
          .map(ExpenseModel.fromJson)
          .toList();
      _budgets = ApiClient.extractList(results[2], preferredKeys: ['budgets'])
          .map(BudgetModel.fromJson)
          .toList();
      _vendorBills =
          ApiClient.extractList(results[3], preferredKeys: ['bills', 'vendorBills'])
              .map(VendorBillModel.fromJson)
              .toList();
      _payments = ApiClient.extractList(results[4], preferredKeys: ['payments']);
      _departmentBudgets =
          ApiClient.extractList(results[5], preferredKeys: ['budgets'])
              .map(BudgetModel.fromJson)
              .toList();
      _projectBudgets =
          ApiClient.extractList(results[6], preferredKeys: ['budgets'])
              .map(BudgetModel.fromJson)
              .toList();
      _budgetAlerts =
          ApiClient.extractList(results[7], preferredKeys: ['alerts']);
    });
  }

  Future<void> fetchInvoices() async {
    if (!_guardAccess()) return;
    await runSafe(() async {
      final res = await apiClient.get('/api/finance/invoices');
      _invoices = ApiClient.extractList(res, preferredKeys: ['invoices'])
          .map(InvoiceModel.fromJson)
          .toList();
    });
  }

  Future<bool> createInvoice(Map<String, dynamic> payload) async {
    if (!_guardAccess()) return false;
    final res = await runSafe(() async {
      await apiClient.post('/api/finance/invoices', body: payload);
      await fetchInvoices();
      return true;
    });
    return res ?? false;
  }

  Future<bool> deleteInvoice(String id) async {
    if (!_guardAccess()) return false;
    final res = await runSafe(() async {
      await apiClient.delete('/api/finance/invoices/$id');
      await fetchInvoices();
      return true;
    });
    return res ?? false;
  }

  Future<void> fetchExpenses() async {
    if (!_guardAccess()) return;
    await runSafe(() async {
      final res = await apiClient.get('/api/finance/expenses');
      _expenses = ApiClient.extractList(res, preferredKeys: ['expenses'])
          .map(ExpenseModel.fromJson)
          .toList();
    });
  }

  Future<bool> createExpense(Map<String, dynamic> payload) async {
    if (!_guardAccess()) return false;
    final res = await runSafe(() async {
      await apiClient.post('/api/finance/expenses', body: payload);
      await fetchExpenses();
      return true;
    });
    return res ?? false;
  }

  Future<bool> actionExpense(String id, String action) async {
    if (!_guardAccess()) return false;
    final res = await runSafe(() async {
      await apiClient.put('/api/finance/expenses/$id/$action');
      await fetchExpenses();
      return true;
    });
    return res ?? false;
  }

  Future<void> fetchBudgets() async {
    if (!_guardAccess()) return;
    await runSafe(() async {
      final results = await Future.wait([
        apiClient.get('/api/finance/budgets').catchError((_) => null),
        apiClient.get('/api/finance/department-budgets').catchError((_) => null),
        apiClient.get('/api/finance/project-budgets').catchError((_) => null),
        apiClient
            .get('/api/finance/project-budget-alerts')
            .catchError((_) => null),
      ]);
      _budgets = ApiClient.extractList(results[0], preferredKeys: ['budgets'])
          .map(BudgetModel.fromJson)
          .toList();
      _departmentBudgets =
          ApiClient.extractList(results[1], preferredKeys: ['budgets'])
              .map(BudgetModel.fromJson)
              .toList();
      _projectBudgets =
          ApiClient.extractList(results[2], preferredKeys: ['budgets'])
              .map(BudgetModel.fromJson)
              .toList();
      _budgetAlerts =
          ApiClient.extractList(results[3], preferredKeys: ['alerts']);
    });
  }

  Future<void> fetchVendorBills() async {
    if (!_guardAccess()) return;
    await runSafe(() async {
      final res = await apiClient.get('/api/finance/vendor-bills');
      _vendorBills =
          ApiClient.extractList(res, preferredKeys: ['bills', 'vendorBills'])
              .map(VendorBillModel.fromJson)
              .toList();
    });
  }

  Future<bool> payVendorBill(String id, {Map<String, dynamic>? payload}) async {
    if (!_guardAccess()) return false;
    final res = await runSafe(() async {
      await apiClient.post('/api/finance/vendor-bills/$id/pay',
          body: payload ?? {});
      await fetchVendorBills();
      return true;
    });
    return res ?? false;
  }

  Future<void> fetchPayments() async {
    if (!_guardAccess()) return;
    await runSafe(() async {
      final res = await apiClient.get('/api/finance/payments');
      _payments = ApiClient.extractList(res, preferredKeys: ['payments']);
    });
  }
}
