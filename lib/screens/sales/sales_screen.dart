import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/crm_sales_provider.dart';
import '../../widgets/common_widgets.dart';

class SalesScreen extends StatefulWidget {
  const SalesScreen({super.key});

  @override
  State<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends State<SalesScreen> {
  int _tabIndex = 0;
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';

  String? _quoteStatusFilter;
  SalesQuoteSortField _quoteSort = SalesQuoteSortField.totalHighToLow;

  String? _orderStatusFilter;
  SalesOrderSortField _orderSort = SalesOrderSortField.dateNewest;

  static const _tabs = [
    'Overview',
    'Quotations',
    'Orders',
    'Catalog',
    'Collections',
    'Targets & Subs',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<CrmSalesProvider>().fetchSalesAll();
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

  String _quoteSortLabel(SalesQuoteSortField f) {
    return switch (f) {
      SalesQuoteSortField.totalHighToLow => 'Value (High → Low)',
      SalesQuoteSortField.totalLowToHigh => 'Value (Low → High)',
      SalesQuoteSortField.validUntilSoonest => 'Expiry (Soonest)',
      SalesQuoteSortField.customerAsc => 'Customer (A → Z)',
    };
  }

  String _orderSortLabel(SalesOrderSortField f) {
    return switch (f) {
      SalesOrderSortField.dateNewest => 'Date (Newest)',
      SalesOrderSortField.dateOldest => 'Date (Oldest)',
      SalesOrderSortField.totalHighToLow => 'Value (High → Low)',
      SalesOrderSortField.totalLowToHigh => 'Value (Low → High)',
      SalesOrderSortField.customerAsc => 'Customer (A → Z)',
    };
  }

  @override
  Widget build(BuildContext context) {
    final sales = context.watch<CrmSalesProvider>();
    final symbol = context.watch<AuthProvider>().orgProfile.currencySymbol;

    return Column(
      children: [
        PremiumTabBar(
          labels: _tabs,
          selectedIndex: _tabIndex,
          onSelected: _switchTab,
        ),
        const Divider(height: 1),
        if (sales.errorMessage != null)
          ErrorBanner(
            message: sales.errorMessage!,
            isForbidden: sales.isForbidden,
            onDismiss: sales.clearError,
          ),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            switchInCurve: Curves.easeOutCubic,
            child: KeyedSubtree(
              key: ValueKey(_tabIndex),
              child: RefreshIndicator(
                onRefresh: sales.fetchSalesAll,
                child: switch (_tabIndex) {
                  0 => _buildOverviewTab(sales, symbol),
                  1 => _buildQuotationsTab(sales, symbol),
                  2 => _buildOrdersTab(sales, symbol),
                  3 => _buildCatalogTab(sales),
                  4 => _buildCollectionsTab(sales),
                  5 => _buildTargetsSubsTab(sales),
                  _ => const SizedBox.shrink(),
                },
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOverviewTab(CrmSalesProvider s, String symbol) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        FadeSlideIn(
          child: GradientHeroBanner(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Total Sales Orders Value',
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
                      s.totalOrdersValue,
                      symbol: symbol,
                    ),
                    style: const TextStyle(
                      fontSize: 26,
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
                        'Quotes Value',
                        CurrencyFormatter.format(
                          s.totalQuotationsValue,
                          symbol: symbol,
                        ),
                      ),
                    ),
                    Expanded(
                      child: _heroMetric(
                        'Orders',
                        '${s.orders.length}',
                      ),
                    ),
                    Expanded(
                      child: _heroMetric(
                        'Subscriptions',
                        '${s.subscriptions.length}',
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
          title: 'Sales Summary',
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
            MetricCard(
              label: 'Quotations',
              value: '${s.quotations.length}',
              icon: Icons.request_quote_rounded,
              accentColor: AppTheme.brandIndigo,
              subtitle: '${s.openQuotationsCount} open quotes',
              onTap: () => _switchTab(1),
            ),
            MetricCard(
              label: 'Sales Orders',
              value: '${s.orders.length}',
              icon: Icons.shopping_bag_rounded,
              accentColor: AppTheme.accentEmerald,
              subtitle: CurrencyFormatter.format(
                s.totalOrdersValue,
                symbol: symbol,
              ),
              onTap: () => _switchTab(2),
            ),
            MetricCard(
              label: 'Catalog',
              value: '${s.products.length + s.services.length}',
              icon: Icons.inventory_2_rounded,
              accentColor: AppTheme.accentCyan,
              subtitle:
                  '${s.products.length} products • ${s.services.length} services',
              onTap: () => _switchTab(3),
            ),
            MetricCard(
              label: 'Collections',
              value: '${s.collections.length}',
              icon: Icons.account_balance_wallet_rounded,
              accentColor: AppTheme.accentAmber,
              subtitle: 'Follow-ups & reminders',
              onTap: () => _switchTab(4),
            ),
            MetricCard(
              label: 'Targets & Subs',
              value: '${s.targets.length} / ${s.subscriptions.length}',
              icon: Icons.track_changes_rounded,
              accentColor: AppTheme.accentViolet,
              subtitle: '${s.commissions.length} commissions',
              onTap: () => _switchTab(5),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildQuotationsTab(CrmSalesProvider s, String symbol) {
    final filtered = s.filterAndSortQuotations(
      query: _searchQuery,
      statusFilter: _quoteStatusFilter,
      sortBy: _quoteSort,
    );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionHeader(
          title: 'Sales Quotations (${s.quotations.length})',
          subtitle: CurrencyFormatter.format(
            s.totalQuotationsValue,
            symbol: symbol,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildSearchBox('Search quote #, customer, status...'),
            ),
            const SizedBox(width: 8),
            Badge(
              isLabelVisible: _quoteStatusFilter != null,
              label: const Text('1'),
              backgroundColor: AppTheme.brandIndigo,
              child: IconButton.outlined(
                tooltip: 'Filter status',
                style: _toolbarBtnStyle(active: _quoteStatusFilter != null),
                icon: Icon(
                  Icons.tune_rounded,
                  size: 20,
                  color: _quoteStatusFilter != null
                      ? AppTheme.brandIndigo
                      : AppTheme.textPrimary,
                ),
                onPressed: () => _openStatusFilter(
                  title: 'Filter Quotations',
                  statuses: s.uniqueQuotationStatuses,
                  current: _quoteStatusFilter,
                  onApply: (v) => setState(() => _quoteStatusFilter = v),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.outlined(
              tooltip: 'Sort quotes',
              style: _toolbarBtnStyle(),
              icon: const Icon(Icons.sort_rounded, size: 20),
              onPressed: () => _openSortSheet<SalesQuoteSortField>(
                title: 'Sort Quotations By',
                values: SalesQuoteSortField.values,
                selected: _quoteSort,
                labelOf: _quoteSortLabel,
                onSelected: (v) => setState(() => _quoteSort = v),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _resultCountRow(
          filtered.length,
          s.quotations.length,
          'quotations',
          _quoteSortLabel(_quoteSort),
        ),
        const SizedBox(height: 12),
        if (filtered.isEmpty)
          const EmptyStateView(
            icon: Icons.request_quote_outlined,
            title: 'No sales quotations found',
          )
        else
          ...filtered.map(
            (q) => FadeSlideIn(
              child: PremiumSurfaceCard(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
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
                                q.quoteNumber.isNotEmpty
                                    ? q.quoteNumber
                                    : 'Quotation',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14.5,
                                ),
                              ),
                              Text(
                                [
                                  if (q.customerName.isNotEmpty) q.customerName,
                                  if (q.validUntil.isNotEmpty)
                                    'Valid until ${q.validUntil}',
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
                              CurrencyFormatter.format(q.total, symbol: symbol),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppTheme.brandIndigo,
                              ),
                            ),
                            if (q.status.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              StatusBadge(label: q.status),
                            ],
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerRight,
                      child: FilledButton.tonalIcon(
                        onPressed: () => s.convertQuotationToOrder(q.id),
                        icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                        label: const Text('Convert to Order'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildOrdersTab(CrmSalesProvider s, String symbol) {
    final filtered = s.filterAndSortOrders(
      query: _searchQuery,
      statusFilter: _orderStatusFilter,
      sortBy: _orderSort,
    );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionHeader(
          title: 'Sales Orders (${s.orders.length})',
          subtitle: CurrencyFormatter.format(s.totalOrdersValue, symbol: symbol),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildSearchBox('Search order #, customer, status...'),
            ),
            const SizedBox(width: 8),
            Badge(
              isLabelVisible: _orderStatusFilter != null,
              label: const Text('1'),
              backgroundColor: AppTheme.brandIndigo,
              child: IconButton.outlined(
                tooltip: 'Filter orders',
                style: _toolbarBtnStyle(active: _orderStatusFilter != null),
                icon: Icon(
                  Icons.tune_rounded,
                  size: 20,
                  color: _orderStatusFilter != null
                      ? AppTheme.brandIndigo
                      : AppTheme.textPrimary,
                ),
                onPressed: () => _openStatusFilter(
                  title: 'Filter Sales Orders',
                  statuses: s.uniqueOrderStatuses,
                  current: _orderStatusFilter,
                  onApply: (v) => setState(() => _orderStatusFilter = v),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.outlined(
              tooltip: 'Sort orders',
              style: _toolbarBtnStyle(),
              icon: const Icon(Icons.sort_rounded, size: 20),
              onPressed: () => _openSortSheet<SalesOrderSortField>(
                title: 'Sort Orders By',
                values: SalesOrderSortField.values,
                selected: _orderSort,
                labelOf: _orderSortLabel,
                onSelected: (v) => setState(() => _orderSort = v),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _resultCountRow(
          filtered.length,
          s.orders.length,
          'orders',
          _orderSortLabel(_orderSort),
        ),
        const SizedBox(height: 12),
        if (filtered.isEmpty)
          const EmptyStateView(
            icon: Icons.shopping_bag_outlined,
            title: 'No sales orders found',
          )
        else
          ...filtered.map(
            (o) => FadeSlideIn(
              child: PremiumSurfaceCard(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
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
                                o.orderNumber.isNotEmpty
                                    ? o.orderNumber
                                    : 'Sales Order',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14.5,
                                ),
                              ),
                              Text(
                                [
                                  if (o.customerName.isNotEmpty) o.customerName,
                                  if (o.orderDate.isNotEmpty) o.orderDate,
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
                              CurrencyFormatter.format(o.total, symbol: symbol),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppTheme.brandIndigo,
                              ),
                            ),
                            if (o.status.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              StatusBadge(label: o.status),
                            ],
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () => s.createInvoiceFromOrder(o.id),
                          icon: const Icon(Icons.receipt_long_outlined, size: 16),
                          label: const Text('Create Invoice'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => s.createProjectFromOrder(o.id),
                          icon: const Icon(Icons.workspaces_outlined, size: 16),
                          label: const Text('Create Project'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildCatalogTab(CrmSalesProvider s) {
    final q = _searchQuery.trim().toLowerCase();
    final prods = q.isEmpty
        ? s.products
        : s.products
            .where((p) =>
                p.values.any((v) => v.toString().toLowerCase().contains(q)))
            .toList();
    final servs = q.isEmpty
        ? s.services
        : s.services
            .where((p) =>
                p.values.any((v) => v.toString().toLowerCase().contains(q)))
            .toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildSearchBox('Search products and services...'),
        const SizedBox(height: 14),
        SectionHeader(title: 'Products (${prods.length})'),
        const SizedBox(height: 8),
        if (prods.isEmpty)
          const PremiumSurfaceCard(
            child: Text(
              'No products found.',
              style: TextStyle(color: AppTheme.textMuted),
            ),
          )
        else
          ...prods.map(
            (e) => GenericRecordCard(record: e, icon: Icons.inventory_2_rounded),
          ),
        const SizedBox(height: 16),
        SectionHeader(title: 'Services (${servs.length})'),
        const SizedBox(height: 8),
        if (servs.isEmpty)
          const PremiumSurfaceCard(
            child: Text(
              'No services found.',
              style: TextStyle(color: AppTheme.textMuted),
            ),
          )
        else
          ...servs.map(
            (e) => GenericRecordCard(
              record: e,
              icon: Icons.miscellaneous_services_rounded,
            ),
          ),
      ],
    );
  }

  Widget _buildCollectionsTab(CrmSalesProvider s) {
    final q = _searchQuery.trim().toLowerCase();
    final filtered = q.isEmpty
        ? s.collections
        : s.collections
            .where((c) =>
                c.values.any((v) => v.toString().toLowerCase().contains(q)))
            .toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionHeader(
          title: 'Collections (${s.collections.length})',
          subtitle: 'Outstanding receivables & follow-ups',
        ),
        const SizedBox(height: 12),
        _buildSearchBox('Search collections...'),
        const SizedBox(height: 12),
        if (filtered.isEmpty)
          const EmptyStateView(
            icon: Icons.account_balance_outlined,
            title: 'No collections pending',
          )
        else
          ...filtered.map((col) {
            final id = (col['id'] ?? col['_id'] ?? '').toString();
            return GenericRecordCard(
              record: col,
              icon: Icons.notifications_active_outlined,
              trailing: OutlinedButton(
                onPressed:
                    id.isEmpty ? null : () => s.sendCollectionReminder(id),
                child: const Text('Remind'),
              ),
            );
          }),
      ],
    );
  }

  Widget _buildTargetsSubsTab(CrmSalesProvider s) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionHeader(title: 'Sales Targets (${s.targets.length})'),
        const SizedBox(height: 8),
        if (s.targets.isEmpty)
          const PremiumSurfaceCard(
            child: Text(
              'No sales targets configured.',
              style: TextStyle(color: AppTheme.textMuted),
            ),
          )
        else
          ...s.targets.map(
            (e) => GenericRecordCard(
              record: e,
              icon: Icons.track_changes_rounded,
            ),
          ),
        const SizedBox(height: 16),
        SectionHeader(title: 'Subscriptions (${s.subscriptions.length})'),
        const SizedBox(height: 8),
        if (s.subscriptions.isEmpty)
          const PremiumSurfaceCard(
            child: Text(
              'No active subscriptions found.',
              style: TextStyle(color: AppTheme.textMuted),
            ),
          )
        else
          ...s.subscriptions.map(
            (e) => GenericRecordCard(
              record: e,
              icon: Icons.autorenew_rounded,
            ),
          ),
        const SizedBox(height: 16),
        SectionHeader(title: 'Commissions (${s.commissions.length})'),
        const SizedBox(height: 8),
        if (s.commissions.isEmpty)
          const PremiumSurfaceCard(
            child: Text(
              'No commissions recorded.',
              style: TextStyle(color: AppTheme.textMuted),
            ),
          )
        else
          ...s.commissions.map((c) {
            final id = (c['id'] ?? c['_id'] ?? '').toString();
            final status = (c['status'] ?? '').toString();
            final isApproved = status.toLowerCase().contains('approv');
            return GenericRecordCard(
              record: c,
              icon: Icons.workspace_premium_outlined,
              trailing: isApproved
                  ? StatusBadge(label: status)
                  : FilledButton.tonal(
                      onPressed:
                          id.isEmpty ? null : () => s.approveCommission(id),
                      child: const Text('Approve'),
                    ),
            );
          }),
      ],
    );
  }

  Future<void> _openStatusFilter({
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
                        (st) => ChoiceChip(
                          label: Text(st.replaceAll('_', ' ')),
                          selected: temp == st,
                          onSelected: (_) => setModalState(() => temp = st),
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

  Future<void> _openSortSheet<T>({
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
                  final sel = option == selected;
                  return ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      sel
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_off_rounded,
                      color: sel ? AppTheme.brandIndigo : AppTheme.textMuted,
                    ),
                    title: Text(
                      labelOf(option),
                      style: TextStyle(
                        fontWeight: sel ? FontWeight.w600 : FontWeight.w500,
                        color:
                            sel ? AppTheme.brandIndigo : AppTheme.textPrimary,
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

  Widget _resultCountRow(
    int showing,
    int total,
    String noun,
    String sortLabel,
  ) {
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
}
