import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../models/finance_models.dart';
import '../../providers/auth_provider.dart';
import '../../providers/finance_provider.dart';
import '../../providers/reimbursement_provider.dart';
import '../../widgets/common_widgets.dart';
import '../hrms/reimbursements_tab.dart';

class FinanceScreen extends StatefulWidget {
  const FinanceScreen({super.key});

  @override
  State<FinanceScreen> createState() => _FinanceScreenState();
}

class _FinanceScreenState extends State<FinanceScreen> {
  int _tabIndex = 0;

  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';

  // Invoices filter & sort
  String? _invoiceStatusFilter;
  InvoiceSortField _invoiceSort = InvoiceSortField.dateNewest;

  // Vendor bills filter & sort
  String? _billStatusFilter;
  VendorBillSortField _billSort = VendorBillSortField.dateNewest;

  // Expenses filter & sort
  String? _expenseStatusFilter;
  String? _expenseCategoryFilter;
  ExpenseSortField _expenseSort = ExpenseSortField.dateNewest;

  static const _tabs = [
    'Overview',
    'Invoices',
    'Vendor Bills',
    'Expenses',
    'Budgets',
    'Payments',
    'Reimbursement Settlement',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final auth = context.read<AuthProvider>();
      if (auth.canViewAllFinancialTransactions) {
        context.read<FinanceProvider>().fetchAllFinance();
        context.read<ReimbursementProvider>().fetchClaims();
      }
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _switchTab(int idx) {
    _searchCtrl.clear();
    setState(() {
      _tabIndex = idx;
      _searchQuery = '';
    });
  }

  String _invoiceSortLabel(InvoiceSortField f) {
    return switch (f) {
      InvoiceSortField.dateNewest => 'Date (Newest)',
      InvoiceSortField.dateOldest => 'Date (Oldest)',
      InvoiceSortField.amountHighToLow => 'Amount (High → Low)',
      InvoiceSortField.amountLowToHigh => 'Amount (Low → High)',
      InvoiceSortField.dueDateSoonest => 'Due Date (Soonest)',
      InvoiceSortField.customerAsc => 'Customer (A → Z)',
    };
  }

  String _billSortLabel(VendorBillSortField f) {
    return switch (f) {
      VendorBillSortField.dateNewest => 'Date (Newest)',
      VendorBillSortField.dateOldest => 'Date (Oldest)',
      VendorBillSortField.amountHighToLow => 'Amount (High → Low)',
      VendorBillSortField.amountLowToHigh => 'Amount (Low → High)',
      VendorBillSortField.dueDateSoonest => 'Due Date (Soonest)',
      VendorBillSortField.vendorAsc => 'Vendor (A → Z)',
    };
  }

  String _expenseSortLabel(ExpenseSortField f) {
    return switch (f) {
      ExpenseSortField.dateNewest => 'Date (Newest)',
      ExpenseSortField.dateOldest => 'Date (Oldest)',
      ExpenseSortField.amountHighToLow => 'Amount (High → Low)',
      ExpenseSortField.amountLowToHigh => 'Amount (Low → High)',
      ExpenseSortField.categoryAsc => 'Category (A → Z)',
    };
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (!auth.canViewAllFinancialTransactions) {
      return const AccessRestrictedView(
        message: 'Access Restricted',
        detail:
            'Financial ledgers, invoices, vendor bills, and budgets are restricted to Top Management and Accounting roles.',
      );
    }

    final finance = context.watch<FinanceProvider>();
    final symbol = auth.orgProfile.currencySymbol;

    return Column(
      children: [
        PremiumTabBar(
          labels: _tabs,
          selectedIndex: _tabIndex,
          onSelected: _switchTab,
        ),
        const Divider(height: 1),
        if (finance.errorMessage != null && _tabIndex != 6)
          ErrorBanner(
            message: finance.errorMessage!,
            isForbidden: finance.isForbidden,
            onDismiss: finance.clearError,
          ),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            switchInCurve: Curves.easeOutCubic,
            child: KeyedSubtree(
              key: ValueKey(_tabIndex),
              child: switch (_tabIndex) {
                0 => _buildOverviewTab(finance, symbol),
                1 => _buildInvoicesTab(finance, symbol),
                2 => _buildVendorBillsTab(finance, symbol),
                3 => _buildExpensesTab(finance, symbol),
                4 => _buildBudgetsTab(finance, symbol),
                5 => _buildPaymentsTab(finance),
                6 => const ReimbursementsTab(),
                _ => const SizedBox.shrink(),
              },
            ),
          ),
        ),
      ],
    );
  }

  // ===========================================================================
  // 1. FINANCE EXECUTIVE OVERVIEW
  // ===========================================================================
  Widget _buildOverviewTab(FinanceProvider f, String symbol) {
    final reim = context.watch<ReimbursementProvider>();
    final budgetPct = (f.overallBudgetUtilization * 100).round();

    return RefreshIndicator(
      onRefresh: () async {
        await Future.wait([
          f.fetchAllFinance(),
          reim.fetchClaims(),
        ]);
      },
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
                              'Total Invoiced Revenue',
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
                                  f.totalInvoicedAmount,
                                  symbol: symbol,
                                ),
                                style: const TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                  letterSpacing: -0.5,
                                ),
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
                          '$budgetPct% Budget Used',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      minHeight: 6,
                      value: f.overallBudgetUtilization,
                      backgroundColor: Colors.white.withValues(alpha: 0.18),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        budgetPct > 85
                            ? const Color(0xFFFB7185)
                            : const Color(0xFF34D399),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _heroMetric(
                          'Collected',
                          CurrencyFormatter.format(
                            f.paidInvoicesAmount,
                            symbol: symbol,
                          ),
                        ),
                      ),
                      Expanded(
                        child: _heroMetric(
                          'Open Payables',
                          CurrencyFormatter.format(
                            f.unpaidVendorBillsAmount,
                            symbol: symbol,
                          ),
                        ),
                      ),
                      Expanded(
                        child: _heroMetric(
                          'Net Position',
                          CurrencyFormatter.format(
                            f.netPosition,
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
          const SizedBox(height: 18),
          const SectionHeader(
            title: 'Ledger Breakdown',
            subtitle: 'Tap any KPI card to drill into records',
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
              MetricCard(
                label: 'Invoices',
                value: CurrencyFormatter.format(
                  f.pendingInvoicesAmount,
                  symbol: symbol,
                ),
                icon: Icons.receipt_long_rounded,
                accentColor: AppTheme.accentEmerald,
                subtitle:
                    '${f.invoices.length} total • ${f.overdueInvoicesCount} overdue',
                onTap: () => _switchTab(1),
              ),
              MetricCard(
                label: 'Vendor Bills',
                value: CurrencyFormatter.format(
                  f.unpaidVendorBillsAmount,
                  symbol: symbol,
                ),
                icon: Icons.description_rounded,
                accentColor: AppTheme.accentAmber,
                subtitle:
                    '${f.unpaidVendorBillsCount} unpaid of ${f.vendorBills.length}',
                onTap: () => _switchTab(2),
              ),
              MetricCard(
                label: 'Expenses',
                value: CurrencyFormatter.format(
                  f.totalExpensesAmount,
                  symbol: symbol,
                ),
                icon: Icons.money_off_csred_rounded,
                accentColor: AppTheme.accentRose,
                subtitle: '${f.pendingExpensesCount} pending approval',
                onTap: () => _switchTab(3),
              ),
              MetricCard(
                label: 'Budgets',
                value: CurrencyFormatter.format(
                  f.totalBudgetSpent,
                  symbol: symbol,
                ),
                icon: Icons.pie_chart_rounded,
                accentColor: AppTheme.brandIndigo,
                subtitle:
                    'of ${CurrencyFormatter.format(f.totalBudgetAllocated, symbol: symbol)}',
                onTap: () => _switchTab(4),
              ),
              MetricCard(
                label: 'Payments',
                value: '${f.payments.length}',
                icon: Icons.payments_rounded,
                accentColor: AppTheme.accentCyan,
                subtitle: 'Recorded transactions',
                onTap: () => _switchTab(5),
              ),
              MetricCard(
                label: 'Stage 2 Claims',
                value: '${reim.awaitingFinanceCount}',
                icon: Icons.verified_rounded,
                accentColor: AppTheme.accentViolet,
                subtitle: CurrencyFormatter.format(
                  reim.awaitingFinanceAmount,
                  symbol: symbol,
                ),
                onTap: () => _switchTab(6),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 2. INVOICES TAB
  // ===========================================================================
  Widget _buildInvoicesTab(FinanceProvider f, String symbol) {
    if (f.isLoading && f.invoices.isEmpty) {
      return const ShimmerListPlaceholder();
    }
    final filtered = f.filterAndSortInvoices(
      query: _searchQuery,
      statusFilter: _invoiceStatusFilter,
      sortBy: _invoiceSort,
    );

    return RefreshIndicator(
      onRefresh: f.fetchInvoices,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SectionHeader(
            title: 'Invoices',
            subtitle: 'Accounts receivable & billing ledger',
            trailing: FilledButton.icon(
              onPressed: _showCreateInvoiceDialog,
              icon: const Icon(Icons.add_rounded, size: 17),
              label: const Text('New'),
            ),
          ),
          const SizedBox(height: 12),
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
                label: 'Total Invoiced',
                value: CurrencyFormatter.format(
                  f.totalInvoicedAmount,
                  symbol: symbol,
                ),
                icon: Icons.receipt_long_rounded,
                accentColor: AppTheme.brandIndigo,
                subtitle: '${f.invoices.length} invoices',
              ),
              MetricCard(
                label: 'Pending / Due',
                value: CurrencyFormatter.format(
                  f.pendingInvoicesAmount,
                  symbol: symbol,
                ),
                icon: Icons.schedule_rounded,
                accentColor: AppTheme.accentAmber,
                subtitle: '${f.overdueInvoicesCount} overdue',
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _buildSearchBox('Search invoice #, customer, status...'),
              ),
              const SizedBox(width: 8),
              Badge(
                isLabelVisible: _invoiceStatusFilter != null,
                label: const Text('1'),
                backgroundColor: AppTheme.brandIndigo,
                child: IconButton.outlined(
                  tooltip: 'Filter status',
                  style: _toolbarBtnStyle(active: _invoiceStatusFilter != null),
                  icon: Icon(
                    Icons.tune_rounded,
                    size: 20,
                    color: _invoiceStatusFilter != null
                        ? AppTheme.brandIndigo
                        : AppTheme.textPrimary,
                  ),
                  onPressed: () => _openSingleStatusFilterSheet(
                    title: 'Filter Invoices by Status',
                    statuses: f.uniqueInvoiceStatuses,
                    current: _invoiceStatusFilter,
                    onApply: (val) =>
                        setState(() => _invoiceStatusFilter = val),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.outlined(
                tooltip: 'Sort invoices',
                style: _toolbarBtnStyle(),
                icon: const Icon(Icons.sort_rounded, size: 20),
                onPressed: _openInvoiceSortSheet,
              ),
            ],
          ),
          const SizedBox(height: 10),
          _resultCountRow(
            showing: filtered.length,
            total: f.invoices.length,
            noun: 'invoices',
            sortLabel: _invoiceSortLabel(_invoiceSort),
          ),
          if (_invoiceStatusFilter != null || _searchQuery.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                if (_invoiceStatusFilter != null)
                  InputChip(
                    label: Text('Status: $_invoiceStatusFilter'),
                    onDeleted: () =>
                        setState(() => _invoiceStatusFilter = null),
                  ),
                ActionChip(
                  label: const Text('Clear all'),
                  avatar: const Icon(Icons.close_rounded, size: 14),
                  onPressed: () {
                    _searchCtrl.clear();
                    setState(() {
                      _searchQuery = '';
                      _invoiceStatusFilter = null;
                    });
                  },
                ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          if (filtered.isEmpty)
            EmptyStateView(
              icon: Icons.receipt_long_outlined,
              title: f.invoices.isEmpty
                  ? 'No invoices found'
                  : 'No matching invoices',
              actionLabel:
                  f.invoices.isEmpty ? 'Create Invoice' : 'Reset Filters',
              onAction: f.invoices.isEmpty
                  ? _showCreateInvoiceDialog
                  : () {
                      _searchCtrl.clear();
                      setState(() {
                        _searchQuery = '';
                        _invoiceStatusFilter = null;
                      });
                    },
            )
          else
            ...filtered.map(
              (inv) => FadeSlideIn(
                child: PremiumSurfaceCard(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  onTap: () => _openInvoiceDetail(inv, symbol),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppTheme.accentEmerald.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.receipt_long_rounded,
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
                              inv.invoiceNumber.isNotEmpty
                                  ? inv.invoiceNumber
                                  : 'Invoice',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14.5,
                              ),
                            ),
                            Text(
                              [
                                if (inv.customerName.isNotEmpty)
                                  inv.customerName,
                                if (inv.dueDate.isNotEmpty)
                                  'Due ${inv.dueDate}',
                              ].join(' • '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            CurrencyFormatter.format(inv.total, symbol: symbol),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              color: AppTheme.brandIndigo,
                            ),
                          ),
                          const SizedBox(height: 4),
                          StatusBadge(label: inv.status),
                        ],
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

  Future<void> _openInvoiceDetail(InvoiceModel inv, String symbol) async {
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
                        inv.invoiceNumber.isNotEmpty
                            ? inv.invoiceNumber
                            : 'Invoice Details',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    StatusBadge(label: inv.status),
                  ],
                ),
                const SizedBox(height: 14),
                PremiumSurfaceCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      _specRow('Customer', inv.customerName),
                      _specRow('Issue Date', inv.issueDate),
                      _specRow('Due Date', inv.dueDate),
                      _specRow(
                        'Subtotal',
                        CurrencyFormatter.format(inv.amount, symbol: symbol),
                      ),
                      _specRow(
                        'Tax',
                        CurrencyFormatter.format(inv.tax, symbol: symbol),
                      ),
                      _specRow(
                        'Total',
                        CurrencyFormatter.format(inv.total, symbol: symbol),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: () async {
                    Navigator.of(ctx).pop();
                    await context.read<FinanceProvider>().deleteInvoice(inv.id);
                  },
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 18,
                    color: AppTheme.accentRose,
                  ),
                  label: const Text(
                    'Delete Invoice',
                    style: TextStyle(color: AppTheme.accentRose),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showCreateInvoiceDialog() async {
    final custCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    final dueCtrl = TextEditingController(
      text: DateFormat('yyyy-MM-dd')
          .format(DateTime.now().add(const Duration(days: 30))),
    );

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create Invoice'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: custCtrl,
                decoration: const InputDecoration(labelText: 'Customer Name *'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: amountCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Total Amount *'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: dueCtrl,
                decoration:
                    const InputDecoration(labelText: 'Due Date (YYYY-MM-DD)'),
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
              final amt = double.tryParse(amountCtrl.text.trim()) ?? 0;
              if (custCtrl.text.trim().isEmpty || amt <= 0) return;
              final ok = await context.read<FinanceProvider>().createInvoice({
                'customerName': custCtrl.text.trim(),
                'amount': amt,
                'total': amt,
                'dueDate': dueCtrl.text.trim(),
                'status': 'sent',
              });
              if (ok && ctx.mounted) Navigator.of(ctx).pop();
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 3. VENDOR BILLS TAB
  // ===========================================================================
  Widget _buildVendorBillsTab(FinanceProvider f, String symbol) {
    if (f.isLoading && f.vendorBills.isEmpty) {
      return const ShimmerListPlaceholder();
    }
    final filtered = f.filterAndSortVendorBills(
      query: _searchQuery,
      statusFilter: _billStatusFilter,
      sortBy: _billSort,
    );

    return RefreshIndicator(
      onRefresh: f.fetchVendorBills,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const SectionHeader(
            title: 'Vendor Bills',
            subtitle: 'Accounts payable & supplier settlements',
          ),
          const SizedBox(height: 12),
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
                label: 'Unpaid Bills',
                value: CurrencyFormatter.format(
                  f.unpaidVendorBillsAmount,
                  symbol: symbol,
                ),
                icon: Icons.pending_actions_rounded,
                accentColor: AppTheme.accentAmber,
                subtitle: '${f.unpaidVendorBillsCount} awaiting payment',
              ),
              MetricCard(
                label: 'Settled Bills',
                value: CurrencyFormatter.format(
                  f.paidVendorBillsAmount,
                  symbol: symbol,
                ),
                icon: Icons.check_circle_rounded,
                accentColor: AppTheme.accentEmerald,
                subtitle: '${f.vendorBills.length} total bills',
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _buildSearchBox('Search bill #, vendor, due date...'),
              ),
              const SizedBox(width: 8),
              Badge(
                isLabelVisible: _billStatusFilter != null,
                label: const Text('1'),
                backgroundColor: AppTheme.brandIndigo,
                child: IconButton.outlined(
                  tooltip: 'Filter bills',
                  style: _toolbarBtnStyle(active: _billStatusFilter != null),
                  icon: Icon(
                    Icons.tune_rounded,
                    size: 20,
                    color: _billStatusFilter != null
                        ? AppTheme.brandIndigo
                        : AppTheme.textPrimary,
                  ),
                  onPressed: () => _openSingleStatusFilterSheet(
                    title: 'Filter Vendor Bills',
                    statuses: f.uniqueBillStatuses,
                    current: _billStatusFilter,
                    onApply: (val) => setState(() => _billStatusFilter = val),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.outlined(
                tooltip: 'Sort bills',
                style: _toolbarBtnStyle(),
                icon: const Icon(Icons.sort_rounded, size: 20),
                onPressed: _openBillSortSheet,
              ),
            ],
          ),
          const SizedBox(height: 10),
          _resultCountRow(
            showing: filtered.length,
            total: f.vendorBills.length,
            noun: 'vendor bills',
            sortLabel: _billSortLabel(_billSort),
          ),
          const SizedBox(height: 12),
          if (filtered.isEmpty)
            const EmptyStateView(
              icon: Icons.description_outlined,
              title: 'No vendor bills found',
            )
          else
            ...filtered.map((b) {
              final isPaid = b.status.toLowerCase() == 'paid';
              return FadeSlideIn(
                child: PremiumSurfaceCard(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color:
                                  AppTheme.accentAmber.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.description_rounded,
                              size: 20,
                              color: AppTheme.accentAmber,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  b.billNumber.isNotEmpty
                                      ? b.billNumber
                                      : 'Vendor Bill',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14.5,
                                  ),
                                ),
                                Text(
                                  [
                                    if (b.vendorName.isNotEmpty) b.vendorName,
                                    if (b.dueDate.isNotEmpty)
                                      'Due ${b.dueDate}',
                                  ].join(' • '),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                CurrencyFormatter.format(
                                  b.amount,
                                  symbol: symbol,
                                ),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                  color: AppTheme.brandIndigo,
                                ),
                              ),
                              const SizedBox(height: 4),
                              StatusBadge(label: b.status),
                            ],
                          ),
                        ],
                      ),
                      if (!isPaid) ...[
                        const SizedBox(height: 10),
                        Align(
                          alignment: Alignment.centerRight,
                          child: FilledButton.tonalIcon(
                            onPressed: () => f.payVendorBill(b.id),
                            icon: const Icon(Icons.payments_outlined, size: 16),
                            label: const Text('Pay Bill'),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  // ===========================================================================
  // 4. EXPENSES TAB
  // ===========================================================================
  Widget _buildExpensesTab(FinanceProvider f, String symbol) {
    if (f.isLoading && f.expenses.isEmpty) {
      return const ShimmerListPlaceholder();
    }
    final filtered = f.filterAndSortExpenses(
      query: _searchQuery,
      statusFilter: _expenseStatusFilter,
      categoryFilter: _expenseCategoryFilter,
      sortBy: _expenseSort,
    );
    final activeFilters = (_expenseStatusFilter != null ? 1 : 0) +
        (_expenseCategoryFilter != null ? 1 : 0);

    return RefreshIndicator(
      onRefresh: f.fetchExpenses,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SectionHeader(
            title: 'Operating Expenses',
            subtitle: 'Review, approve, or reimburse company expenses',
            trailing: FilledButton.icon(
              onPressed: _showCreateExpenseDialog,
              icon: const Icon(Icons.add_rounded, size: 17),
              label: const Text('Add'),
            ),
          ),
          const SizedBox(height: 12),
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
                label: 'Total Expenses',
                value: CurrencyFormatter.format(
                  f.totalExpensesAmount,
                  symbol: symbol,
                ),
                icon: Icons.money_off_csred_rounded,
                accentColor: AppTheme.accentRose,
                subtitle: '${f.expenses.length} entries',
              ),
              MetricCard(
                label: 'Pending Review',
                value: CurrencyFormatter.format(
                  f.pendingExpensesAmount,
                  symbol: symbol,
                ),
                icon: Icons.hourglass_top_rounded,
                accentColor: AppTheme.accentAmber,
                subtitle: '${f.pendingExpensesCount} awaiting approval',
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _buildSearchBox('Search title, category, department...'),
              ),
              const SizedBox(width: 8),
              Badge(
                isLabelVisible: activeFilters > 0,
                label: Text('$activeFilters'),
                backgroundColor: AppTheme.brandIndigo,
                child: IconButton.outlined(
                  tooltip: 'Filter expenses',
                  style: _toolbarBtnStyle(active: activeFilters > 0),
                  icon: Icon(
                    Icons.tune_rounded,
                    size: 20,
                    color: activeFilters > 0
                        ? AppTheme.brandIndigo
                        : AppTheme.textPrimary,
                  ),
                  onPressed: () => _openExpenseFilterSheet(f),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.outlined(
                tooltip: 'Sort expenses',
                style: _toolbarBtnStyle(),
                icon: const Icon(Icons.sort_rounded, size: 20),
                onPressed: _openExpenseSortSheet,
              ),
            ],
          ),
          const SizedBox(height: 10),
          _resultCountRow(
            showing: filtered.length,
            total: f.expenses.length,
            noun: 'expenses',
            sortLabel: _expenseSortLabel(_expenseSort),
          ),
          const SizedBox(height: 12),
          if (filtered.isEmpty)
            const EmptyStateView(
              icon: Icons.money_off_outlined,
              title: 'No finance expenses found',
            )
          else
            ...filtered.map((ex) {
              final lower = ex.status.toLowerCase();
              final pending = lower.contains('pending');
              final approved = !pending && lower.contains('approv');
              return FadeSlideIn(
                child: PremiumSurfaceCard(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              ex.title.isNotEmpty ? ex.title : ex.category,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14.5,
                              ),
                            ),
                          ),
                          Text(
                            CurrencyFormatter.format(ex.amount, symbol: symbol),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppTheme.brandIndigo,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              [
                                if (ex.category.isNotEmpty) ex.category,
                                if (ex.department.isNotEmpty) ex.department,
                                if (ex.date.isNotEmpty) ex.date,
                              ].join(' • '),
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.textMuted,
                              ),
                            ),
                          ),
                          StatusBadge(label: ex.status),
                        ],
                      ),
                      if (pending || approved) ...[
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          children: [
                            if (pending) ...[
                              FilledButton.tonal(
                                onPressed: () =>
                                    f.actionExpense(ex.id, 'approve'),
                                child: const Text('Approve'),
                              ),
                              OutlinedButton(
                                onPressed: () =>
                                    f.actionExpense(ex.id, 'reject'),
                                child: const Text('Reject'),
                              ),
                            ],
                            if (approved)
                              FilledButton.tonal(
                                onPressed: () =>
                                    f.actionExpense(ex.id, 'reimburse'),
                                child: const Text('Mark Reimbursed'),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Future<void> _showCreateExpenseDialog() async {
    final titleCtrl = TextEditingController();
    final catCtrl = TextEditingController(text: 'Operations');
    final amtCtrl = TextEditingController();
    final deptCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Record Expense'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(labelText: 'Title / Merchant *'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: catCtrl,
                decoration: const InputDecoration(labelText: 'Category *'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: amtCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Amount *'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: deptCtrl,
                decoration: const InputDecoration(labelText: 'Department'),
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
              final amt = double.tryParse(amtCtrl.text.trim()) ?? 0;
              if (titleCtrl.text.trim().isEmpty || amt <= 0) return;
              final ok = await context.read<FinanceProvider>().createExpense({
                'title': titleCtrl.text.trim(),
                'category': catCtrl.text.trim(),
                'amount': amt,
                if (deptCtrl.text.trim().isNotEmpty)
                  'department': deptCtrl.text.trim(),
                'date': DateFormat('yyyy-MM-dd').format(DateTime.now()),
              });
              if (ok && ctx.mounted) Navigator.of(ctx).pop();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 5. BUDGETS & PAYMENTS TABS
  // ===========================================================================
  Widget _buildBudgetsTab(FinanceProvider f, String symbol) {
    final pct = (f.overallBudgetUtilization * 100).round();
    final remaining =
        (f.totalBudgetAllocated - f.totalBudgetSpent).clamp(0.0, double.infinity);

    return RefreshIndicator(
      onRefresh: f.fetchBudgets,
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
                              'Total Budget Allocated',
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
                                  f.totalBudgetAllocated,
                                  symbol: symbol,
                                ),
                                style: const TextStyle(
                                  fontSize: 25,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      StatusBadge(label: '$pct% spent'),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      minHeight: 6,
                      value: f.overallBudgetUtilization,
                      backgroundColor: Colors.white.withValues(alpha: 0.18),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        pct > 85
                            ? const Color(0xFFFB7185)
                            : const Color(0xFF34D399),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _heroMetric(
                          'Spent',
                          CurrencyFormatter.format(
                            f.totalBudgetSpent,
                            symbol: symbol,
                          ),
                        ),
                      ),
                      Expanded(
                        child: _heroMetric(
                          'Remaining',
                          CurrencyFormatter.format(remaining, symbol: symbol),
                        ),
                      ),
                      Expanded(
                        child: _heroMetric(
                          'Alerts',
                          '${f.budgetAlerts.length}',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (f.budgets.isEmpty &&
              f.departmentBudgets.isEmpty &&
              f.projectBudgets.isEmpty)
            const EmptyStateView(
              icon: Icons.pie_chart_outline_rounded,
              title: 'No budgets configured',
            )
          else ...[
            if (f.budgets.isNotEmpty) ...[
              SectionHeader(title: 'Company Budgets (${f.budgets.length})'),
              const SizedBox(height: 8),
              ...f.budgets.map((b) => _budgetCard(b, symbol)),
              const SizedBox(height: 14),
            ],
            if (f.departmentBudgets.isNotEmpty) ...[
              SectionHeader(
                title: 'Department Budgets (${f.departmentBudgets.length})',
              ),
              const SizedBox(height: 8),
              ...f.departmentBudgets.map((b) => _budgetCard(b, symbol)),
              const SizedBox(height: 14),
            ],
            if (f.projectBudgets.isNotEmpty) ...[
              SectionHeader(
                title: 'Project Budgets (${f.projectBudgets.length})',
              ),
              const SizedBox(height: 8),
              ...f.projectBudgets.map((b) => _budgetCard(b, symbol)),
            ],
          ],
        ],
      ),
    );
  }

  Widget _budgetCard(BudgetModel b, String symbol) {
    final pct = (b.utilization * 100).round();
    final barColor = pct >= 90
        ? AppTheme.accentRose
        : pct >= 75
            ? AppTheme.accentAmber
            : AppTheme.accentEmerald;
    return PremiumSurfaceCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  b.name.isNotEmpty ? b.name : 'Budget',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14.5,
                  ),
                ),
              ),
              if (b.period.isNotEmpty) StatusBadge(label: b.period),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Spent ${CurrencyFormatter.format(b.spent, symbol: symbol)} of ${CurrencyFormatter.format(b.allocated, symbol: symbol)}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textMuted,
                  ),
                ),
              ),
              Text(
                '$pct%',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: barColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              minHeight: 7,
              value: b.utilization.clamp(0.0, 1.0),
              valueColor: AlwaysStoppedAnimation<Color>(barColor),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentsTab(FinanceProvider f) {
    final q = _searchQuery.trim().toLowerCase();
    final filtered = q.isEmpty
        ? f.payments
        : f.payments
            .where((p) =>
                p.values.any((v) => v.toString().toLowerCase().contains(q)))
            .toList();

    return RefreshIndicator(
      onRefresh: f.fetchPayments,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SectionHeader(
            title: 'Payment Transactions (${f.payments.length})',
            subtitle: 'Completed & pending ledger settlements',
          ),
          const SizedBox(height: 12),
          _buildSearchBox('Search payment ref, payee, method...'),
          const SizedBox(height: 12),
          if (filtered.isEmpty)
            const EmptyStateView(
              icon: Icons.payments_outlined,
              title: 'No payment transactions found',
            )
          else
            ...filtered.map(
              (p) => GenericRecordCard(
                record: p,
                icon: Icons.payments_rounded,
                titleKeys: const [
                  'reference',
                  'paymentNumber',
                  'payee',
                  'vendorName',
                  'id',
                ],
                subtitleKeys: const ['amount', 'method', 'date', 'createdAt'],
              ),
            ),
        ],
      ),
    );
  }

  // ===========================================================================
  // FILTER & SORT BOTTOM SHEETS (all isScrollControlled + SingleChildScrollView)
  // ===========================================================================
  Future<void> _openSingleStatusFilterSheet({
    required String title,
    required List<String> statuses,
    required String? current,
    required ValueChanged<String?> onApply,
  }) async {
    String? temp = current;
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
                      Expanded(
                        child: Text(
                          title,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => setModalState(() => temp = null),
                        child: const Text('Reset'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('All'),
                        selected: temp == null,
                        onSelected: (_) => setModalState(() => temp = null),
                      ),
                      ...statuses.map(
                        (s) => ChoiceChip(
                          label: Text(s.replaceAll('_', ' ')),
                          selected: temp == s,
                          onSelected: (_) => setModalState(() => temp = s),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton(
                      onPressed: () {
                        onApply(temp);
                        Navigator.of(ctx).pop();
                      },
                      child: const Text('Apply Filter'),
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

  Future<void> _openExpenseFilterSheet(FinanceProvider f) async {
    String? tempStatus = _expenseStatusFilter;
    String? tempCategory = _expenseCategoryFilter;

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
                          'Filter Expenses',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => setModalState(() {
                          tempStatus = null;
                          tempCategory = null;
                        }),
                        child: const Text('Reset All'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Status',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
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
                      ...f.uniqueExpenseStatuses.map(
                        (s) => ChoiceChip(
                          label: Text(s.replaceAll('_', ' ')),
                          selected: tempStatus == s,
                          onSelected: (_) =>
                              setModalState(() => tempStatus = s),
                        ),
                      ),
                    ],
                  ),
                  if (f.uniqueExpenseCategories.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    const Text(
                      'Category',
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
                          selected: tempCategory == null,
                          onSelected: (_) =>
                              setModalState(() => tempCategory = null),
                        ),
                        ...f.uniqueExpenseCategories.map(
                          (c) => ChoiceChip(
                            label: Text(c),
                            selected: tempCategory == c,
                            onSelected: (_) =>
                                setModalState(() => tempCategory = c),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton(
                      onPressed: () {
                        setState(() {
                          _expenseStatusFilter = tempStatus;
                          _expenseCategoryFilter = tempCategory;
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

  Future<void> _openInvoiceSortSheet() async {
    await _openGenericSortSheet<InvoiceSortField>(
      title: 'Sort Invoices By',
      values: InvoiceSortField.values,
      selected: _invoiceSort,
      labelOf: _invoiceSortLabel,
      onSelected: (v) => setState(() => _invoiceSort = v),
    );
  }

  Future<void> _openBillSortSheet() async {
    await _openGenericSortSheet<VendorBillSortField>(
      title: 'Sort Vendor Bills By',
      values: VendorBillSortField.values,
      selected: _billSort,
      labelOf: _billSortLabel,
      onSelected: (v) => setState(() => _billSort = v),
    );
  }

  Future<void> _openExpenseSortSheet() async {
    await _openGenericSortSheet<ExpenseSortField>(
      title: 'Sort Expenses By',
      values: ExpenseSortField.values,
      selected: _expenseSort,
      labelOf: _expenseSortLabel,
      onSelected: (v) => setState(() => _expenseSort = v),
    );
  }

  Future<void> _openGenericSortSheet<T>({
    required String title,
    required List<T> values,
    required T selected,
    required String Function(T) labelOf,
    required ValueChanged<T> onSelected,
  }) async {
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
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                ...values.map((option) {
                  final isSel = option == selected;
                  return ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      isSel
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_off_rounded,
                      color: isSel ? AppTheme.brandIndigo : AppTheme.textMuted,
                    ),
                    title: Text(
                      labelOf(option),
                      style: TextStyle(
                        fontWeight: isSel ? FontWeight.w600 : FontWeight.w500,
                        color:
                            isSel ? AppTheme.brandIndigo : AppTheme.textPrimary,
                      ),
                    ),
                    onTap: () {
                      onSelected(option);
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

  // --- Shared Helpers ---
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
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
      padding: const EdgeInsets.all(12),
    );
  }

  Widget _resultCountRow({
    required int showing,
    required int total,
    required String noun,
    required String sortLabel,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            'Showing $showing of $total $noun',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppTheme.textMuted,
            ),
          ),
        ),
        Text(
          sortLabel,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: AppTheme.brandIndigo,
          ),
        ),
      ],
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
              fontSize: 12.5,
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
            width: 110,
            child: Text(
              label,
              style: const TextStyle(fontSize: 12.5, color: AppTheme.textMuted),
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
