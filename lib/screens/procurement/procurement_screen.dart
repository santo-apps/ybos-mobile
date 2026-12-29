import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../models/vendor_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/procurement_provider.dart';
import '../../widgets/common_widgets.dart';

class ProcurementScreen extends StatefulWidget {
  const ProcurementScreen({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<ProcurementScreen> createState() => _ProcurementScreenState();
}

class _ProcurementScreenState extends State<ProcurementScreen> {
  late int _tabIndex;
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';

  // Vendors filter/sort
  String? _vendorCategoryFilter;
  String? _vendorStatusFilter;
  VendorSortField _vendorSort = VendorSortField.nameAsc;

  // PRs filter/sort
  String? _prStatusFilter;
  PrSortField _prSort = PrSortField.dateNewest;

  // POs filter/sort
  String? _poStatusFilter;
  PoSortField _poSort = PoSortField.dateNewest;

  static const _tabs = [
    'Overview',
    'Vendors',
    'PRs',
    'RFQs',
    'Quotations',
    'POs',
    'GRNs',
    'Bills',
  ];

  @override
  void initState() {
    super.initState();
    _tabIndex = widget.initialTab.clamp(0, _tabs.length - 1);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ProcurementProvider>().fetchAllProcurement();
    });
  }

  @override
  void didUpdateWidget(covariant ProcurementScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTab != widget.initialTab) {
      _switchTab(widget.initialTab.clamp(0, _tabs.length - 1));
    }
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

  String _vendorSortLabel(VendorSortField f) {
    return switch (f) {
      VendorSortField.nameAsc => 'Name (A → Z)',
      VendorSortField.nameDesc => 'Name (Z → A)',
      VendorSortField.ratingHighToLow => 'Rating (High → Low)',
      VendorSortField.categoryAsc => 'Category (A → Z)',
    };
  }

  String _prSortLabel(PrSortField f) {
    return switch (f) {
      PrSortField.amountHighToLow => 'Amount (High → Low)',
      PrSortField.amountLowToHigh => 'Amount (Low → High)',
      PrSortField.dateNewest => 'Date (Newest)',
      PrSortField.statusAsc => 'Status (A → Z)',
    };
  }

  String _poSortLabel(PoSortField f) {
    return switch (f) {
      PoSortField.dateNewest => 'Date (Newest)',
      PoSortField.dateOldest => 'Date (Oldest)',
      PoSortField.totalHighToLow => 'Total (High → Low)',
      PoSortField.totalLowToHigh => 'Total (Low → High)',
      PoSortField.vendorAsc => 'Vendor (A → Z)',
    };
  }

  Future<void> _showCreateVendorDialog() async {
    final nameCtrl = TextEditingController();
    final catCtrl = TextEditingController();
    final contactCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final termsCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Centralized Vendor'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Vendor Name *'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: catCtrl,
                decoration: const InputDecoration(labelText: 'Category'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: contactCtrl,
                decoration: const InputDecoration(labelText: 'Contact Person'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: emailCtrl,
                decoration: const InputDecoration(labelText: 'Contact Email'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: phoneCtrl,
                decoration: const InputDecoration(labelText: 'Contact Phone'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: termsCtrl,
                decoration: const InputDecoration(labelText: 'Payment Terms'),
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
              if (nameCtrl.text.trim().isEmpty) return;
              final ok =
                  await context.read<ProcurementProvider>().createVendor({
                'name': nameCtrl.text.trim(),
                'category': catCtrl.text.trim(),
                if (contactCtrl.text.trim().isNotEmpty)
                  'contactName': contactCtrl.text.trim(),
                'email': emailCtrl.text.trim(),
                'phone': phoneCtrl.text.trim(),
                if (termsCtrl.text.trim().isNotEmpty)
                  'paymentTerms': termsCtrl.text.trim(),
              });
              if (ok && ctx.mounted) Navigator.of(ctx).pop();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _showCreatePrDialog() async {
    final titleCtrl = TextEditingController();
    final deptCtrl = TextEditingController();
    final amountCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New Purchase Requisition'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration:
                    const InputDecoration(labelText: 'Requisition Title *'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: deptCtrl,
                decoration: const InputDecoration(labelText: 'Department'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: amountCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration:
                    const InputDecoration(labelText: 'Estimated Amount *'),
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
              if (titleCtrl.text.trim().isEmpty || amt <= 0) return;
              final ok = await context.read<ProcurementProvider>().createPr({
                'title': titleCtrl.text.trim(),
                if (deptCtrl.text.trim().isNotEmpty)
                  'department': deptCtrl.text.trim(),
                'estimatedAmount': amt,
              });
              if (ok && ctx.mounted) Navigator.of(ctx).pop();
            },
            child: const Text('Create PR'),
          ),
        ],
      ),
    );
  }

  Future<void> _openVendorDetail(VendorModel v) async {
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
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.accentCyan.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.storefront_rounded,
                        size: 24,
                        color: AppTheme.accentCyan,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            v.name,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (v.code.isNotEmpty)
                            Text(
                              v.code,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.textMuted,
                              ),
                            ),
                        ],
                      ),
                    ),
                    StatusBadge(label: v.status),
                  ],
                ),
                const SizedBox(height: 14),
                PremiumSurfaceCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      _specRow('Category', v.category),
                      _specRow('Contact', v.contactName),
                      _specRow('Email', v.email),
                      _specRow('Phone', v.phone),
                      _specRow('Payment Terms', v.paymentTerms),
                      if (v.rating > 0)
                        _specRow('Rating', '${v.rating.toStringAsFixed(1)} / 5'),
                      _specRow('Address', v.address),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: () async {
                    Navigator.of(ctx).pop();
                    await context
                        .read<ProcurementProvider>()
                        .deleteVendor(v.id);
                  },
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 18,
                    color: AppTheme.accentRose,
                  ),
                  label: const Text(
                    'Delete Vendor',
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

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ProcurementProvider>();
    final symbol = context.watch<AuthProvider>().orgProfile.currencySymbol;

    return Column(
      children: [
        PremiumTabBar(
          labels: _tabs,
          selectedIndex: _tabIndex,
          onSelected: _switchTab,
        ),
        const Divider(height: 1),
        if (p.errorMessage != null)
          ErrorBanner(
            message: p.errorMessage!,
            isForbidden: p.isForbidden,
            onDismiss: p.clearError,
          ),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            switchInCurve: Curves.easeOutCubic,
            child: KeyedSubtree(
              key: ValueKey(_tabIndex),
              child: RefreshIndicator(
                onRefresh: p.fetchAllProcurement,
                child: switch (_tabIndex) {
                  0 => _buildOverviewTab(p, symbol),
                  1 => _buildVendorsTab(p),
                  2 => _buildPrsTab(p, symbol),
                  3 => _buildRfqsTab(p),
                  4 => _buildQuotationsTab(p, symbol),
                  5 => _buildPosTab(p, symbol),
                  6 => _buildGrnsTab(p),
                  7 => _buildBillsTab(p),
                  _ => const SizedBox.shrink(),
                },
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ===========================================================================
  // 1. PROCUREMENT EXECUTIVE OVERVIEW
  // ===========================================================================
  Widget _buildOverviewTab(ProcurementProvider p, String symbol) {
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
                  'Total Purchase Order Spend',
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
                      p.totalPoSpendValue,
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
                        'Vendors',
                        '${p.activeVendorsCount}/${p.vendors.length}',
                      ),
                    ),
                    Expanded(
                      child: _heroMetric(
                        'Open POs',
                        '${p.openPosCount}',
                      ),
                    ),
                    Expanded(
                      child: _heroMetric(
                        'Pending PRs',
                        '${p.pendingPrsCount}',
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
          title: 'Procurement Pipeline',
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
              label: 'Central Vendors',
              value: '${p.vendors.length}',
              icon: Icons.storefront_rounded,
              accentColor: AppTheme.accentCyan,
              subtitle: p.averageVendorRating > 0
                  ? 'Avg ${p.averageVendorRating.toStringAsFixed(1)}★ rating'
                  : '${p.uniqueVendorCategories.length} categories',
              onTap: () => _switchTab(1),
            ),
            MetricCard(
              label: 'Requisitions',
              value: '${p.prs.length}',
              icon: Icons.shopping_cart_rounded,
              accentColor: AppTheme.accentAmber,
              subtitle: '${p.pendingPrsCount} awaiting approval',
              onTap: () => _switchTab(2),
            ),
            MetricCard(
              label: 'RFQs',
              value: '${p.rfqs.length}',
              icon: Icons.request_quote_rounded,
              accentColor: AppTheme.brandIndigo,
              subtitle: '${p.quotations.length} vendor quotes',
              onTap: () => _switchTab(3),
            ),
            MetricCard(
              label: 'Quotations',
              value: '${p.quotations.length}',
              icon: Icons.request_page_rounded,
              accentColor: AppTheme.accentViolet,
              subtitle: '${p.awardedQuotationsCount} awarded',
              onTap: () => _switchTab(4),
            ),
            MetricCard(
              label: 'Purchase Orders',
              value: '${p.pos.length}',
              icon: Icons.assignment_rounded,
              accentColor: AppTheme.accentEmerald,
              subtitle: '${p.receivedPosCount} received',
              onTap: () => _switchTab(5),
            ),
            MetricCard(
              label: 'GRNs & Bills',
              value: '${p.grns.length} / ${p.bills.length}',
              icon: Icons.inventory_2_rounded,
              accentColor: AppTheme.accentRose,
              subtitle: '${p.unpaidBillsCount} unpaid bills',
              onTap: () => _switchTab(7),
            ),
          ],
        ),
      ],
    );
  }

  // ===========================================================================
  // 2. CENTRALIZED VENDORS TAB
  // ===========================================================================
  Widget _buildVendorsTab(ProcurementProvider p) {
    if (p.isLoading && p.vendors.isEmpty) {
      return const ShimmerListPlaceholder();
    }
    final filtered = p.filterAndSortVendors(
      query: _searchQuery,
      categoryFilter: _vendorCategoryFilter,
      statusFilter: _vendorStatusFilter,
      sortBy: _vendorSort,
    );
    final activeFilters = (_vendorCategoryFilter != null ? 1 : 0) +
        (_vendorStatusFilter != null ? 1 : 0);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionHeader(
          title: 'Centralized Vendors',
          subtitle: 'Single source of truth across Procurement & Assets',
          trailing: FilledButton.icon(
            onPressed: _showCreateVendorDialog,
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
            mainAxisExtent: 110,
          ),
          children: [
            MetricCard(
              label: 'Total Vendors',
              value: '${p.vendors.length}',
              icon: Icons.storefront_rounded,
              accentColor: AppTheme.accentCyan,
              subtitle: '${p.activeVendorsCount} active',
            ),
            MetricCard(
              label: 'Categories',
              value: '${p.uniqueVendorCategories.length}',
              icon: Icons.category_rounded,
              accentColor: AppTheme.brandIndigo,
              subtitle: p.averageVendorRating > 0
                  ? 'Avg ${p.averageVendorRating.toStringAsFixed(1)}★'
                  : 'Supplier groups',
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _buildSearchBox('Search vendor, category, email...'),
            ),
            const SizedBox(width: 8),
            Badge(
              isLabelVisible: activeFilters > 0,
              label: Text('$activeFilters'),
              backgroundColor: AppTheme.brandIndigo,
              child: IconButton.outlined(
                tooltip: 'Filter vendors',
                style: _toolbarBtnStyle(active: activeFilters > 0),
                icon: Icon(
                  Icons.tune_rounded,
                  size: 20,
                  color: activeFilters > 0
                      ? AppTheme.brandIndigo
                      : AppTheme.textPrimary,
                ),
                onPressed: () => _openVendorFilterSheet(p),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.outlined(
              tooltip: 'Sort vendors',
              style: _toolbarBtnStyle(),
              icon: const Icon(Icons.sort_rounded, size: 20),
              onPressed: () => _openSortSheet<VendorSortField>(
                title: 'Sort Vendors By',
                values: VendorSortField.values,
                selected: _vendorSort,
                labelOf: _vendorSortLabel,
                onSelected: (v) => setState(() => _vendorSort = v),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _resultCountRow(
          filtered.length,
          p.vendors.length,
          'vendors',
          _vendorSortLabel(_vendorSort),
        ),
        if (activeFilters > 0 || _searchQuery.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              if (_vendorCategoryFilter != null)
                InputChip(
                  label: Text('Category: $_vendorCategoryFilter'),
                  onDeleted: () => setState(() => _vendorCategoryFilter = null),
                ),
              if (_vendorStatusFilter != null)
                InputChip(
                  label: Text('Status: $_vendorStatusFilter'),
                  onDeleted: () => setState(() => _vendorStatusFilter = null),
                ),
              ActionChip(
                label: const Text('Clear all'),
                avatar: const Icon(Icons.close_rounded, size: 14),
                onPressed: () {
                  _searchCtrl.clear();
                  setState(() {
                    _searchQuery = '';
                    _vendorCategoryFilter = null;
                    _vendorStatusFilter = null;
                  });
                },
              ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        if (filtered.isEmpty)
          EmptyStateView(
            icon: Icons.storefront_outlined,
            title: p.vendors.isEmpty
                ? 'No vendors registered'
                : 'No vendors match your filters',
            actionLabel: p.vendors.isEmpty ? 'Add Vendor' : null,
            onAction: p.vendors.isEmpty ? _showCreateVendorDialog : null,
          )
        else
          ...filtered.map(
            (v) => FadeSlideIn(
              child: PremiumSurfaceCard(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                onTap: () => _openVendorDetail(v),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppTheme.accentCyan.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.storefront_rounded,
                        size: 20,
                        color: AppTheme.accentCyan,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            v.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14.5,
                            ),
                          ),
                          Text(
                            [
                              if (v.category.isNotEmpty) v.category,
                              if (v.contactName.isNotEmpty) v.contactName,
                              if (v.email.isNotEmpty) v.email,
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
                    const SizedBox(width: 8),
                    StatusBadge(label: v.status),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  // ===========================================================================
  // 3. PURCHASE REQUISITIONS (PRs) TAB
  // ===========================================================================
  Widget _buildPrsTab(ProcurementProvider p, String symbol) {
    final filtered = p.filterAndSortPrs(
      query: _searchQuery,
      statusFilter: _prStatusFilter,
      sortBy: _prSort,
    );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionHeader(
          title: 'Purchase Requisitions (${p.prs.length})',
          subtitle: CurrencyFormatter.format(
            p.totalPrEstimatedValue,
            symbol: symbol,
          ),
          trailing: FilledButton.icon(
            onPressed: _showCreatePrDialog,
            icon: const Icon(Icons.add_rounded, size: 17),
            label: const Text('New PR'),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildSearchBox('Search PR #, title, department...'),
            ),
            const SizedBox(width: 8),
            Badge(
              isLabelVisible: _prStatusFilter != null,
              label: const Text('1'),
              backgroundColor: AppTheme.brandIndigo,
              child: IconButton.outlined(
                tooltip: 'Filter PRs',
                style: _toolbarBtnStyle(active: _prStatusFilter != null),
                icon: Icon(
                  Icons.tune_rounded,
                  size: 20,
                  color: _prStatusFilter != null
                      ? AppTheme.brandIndigo
                      : AppTheme.textPrimary,
                ),
                onPressed: () => _openSingleStatusFilter(
                  title: 'Filter Requisitions',
                  statuses: p.uniquePrStatuses,
                  current: _prStatusFilter,
                  onApply: (v) => setState(() => _prStatusFilter = v),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.outlined(
              tooltip: 'Sort PRs',
              style: _toolbarBtnStyle(),
              icon: const Icon(Icons.sort_rounded, size: 20),
              onPressed: () => _openSortSheet<PrSortField>(
                title: 'Sort PRs By',
                values: PrSortField.values,
                selected: _prSort,
                labelOf: _prSortLabel,
                onSelected: (v) => setState(() => _prSort = v),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _resultCountRow(
          filtered.length,
          p.prs.length,
          'requisitions',
          _prSortLabel(_prSort),
        ),
        const SizedBox(height: 12),
        if (filtered.isEmpty)
          EmptyStateView(
            icon: Icons.shopping_cart_outlined,
            title: 'No purchase requisitions found',
            actionLabel: p.prs.isEmpty ? 'Create PR' : null,
            onAction: p.prs.isEmpty ? _showCreatePrDialog : null,
          )
        else
          ...filtered.map((pr) {
            final lower = pr.status.toLowerCase();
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
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                pr.title.isNotEmpty ? pr.title : pr.prNumber,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14.5,
                                ),
                              ),
                              Text(
                                [
                                  if (pr.prNumber.isNotEmpty) pr.prNumber,
                                  if (pr.department.isNotEmpty) pr.department,
                                  if (pr.requesterName.isNotEmpty)
                                    pr.requesterName,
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
                                pr.estimatedAmount,
                                symbol: symbol,
                              ),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppTheme.brandIndigo,
                              ),
                            ),
                            const SizedBox(height: 4),
                            StatusBadge(label: pr.status),
                          ],
                        ),
                      ],
                    ),
                    if (lower.contains('pending') ||
                        (!lower.contains('pending') &&
                            lower.contains('approv'))) ...[
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        children: [
                          if (lower.contains('pending'))
                            FilledButton.tonal(
                              onPressed: () => p.approvePr(pr.id),
                              child: const Text('Approve'),
                            ),
                          if (!lower.contains('pending') &&
                              lower.contains('approv'))
                            OutlinedButton(
                              onPressed: () => p.convertPrToRfq(pr.id),
                              child: const Text('Convert to RFQ'),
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
    );
  }

  // ===========================================================================
  // 4. RFQs, QUOTATIONS, POs, GRNs, BILLS
  // ===========================================================================
  Widget _buildRfqsTab(ProcurementProvider p) {
    final q = _searchQuery.trim().toLowerCase();
    final filtered = p.rfqs.where((r) {
      if (q.isEmpty) return true;
      return '${r.title} ${r.rfqNumber} ${r.status} ${r.dueDate}'
          .toLowerCase()
          .contains(q);
    }).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionHeader(title: 'Requests for Quotation (${p.rfqs.length})'),
        const SizedBox(height: 12),
        _buildSearchBox('Search RFQs...'),
        const SizedBox(height: 12),
        if (filtered.isEmpty)
          const EmptyStateView(
            icon: Icons.request_quote_outlined,
            title: 'No RFQs found',
          )
        else
          ...filtered.map(
            (r) => PremiumSurfaceCard(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          r.title.isNotEmpty ? r.title : r.rfqNumber,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        if (r.dueDate.isNotEmpty)
                          Text(
                            'Due: ${r.dueDate}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.textMuted,
                            ),
                          ),
                      ],
                    ),
                  ),
                  StatusBadge(label: r.status),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildQuotationsTab(ProcurementProvider p, String symbol) {
    final q = _searchQuery.trim().toLowerCase();
    final filtered = p.quotations.where((qt) {
      if (q.isEmpty) return true;
      return '${qt.vendorName} ${qt.quotationNumber} ${qt.status}'
          .toLowerCase()
          .contains(q);
    }).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionHeader(
          title: 'Vendor Quotations (${p.quotations.length})',
          subtitle: CurrencyFormatter.format(
            p.totalQuotationsValue,
            symbol: symbol,
          ),
        ),
        const SizedBox(height: 12),
        _buildSearchBox('Search vendor quotations...'),
        const SizedBox(height: 12),
        if (filtered.isEmpty)
          const EmptyStateView(
            icon: Icons.request_page_outlined,
            title: 'No vendor quotations found',
          )
        else
          ...filtered.map((qt) {
            final isAwarded = qt.status.toLowerCase() == 'awarded';
            return PremiumSurfaceCard(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          qt.vendorName.isNotEmpty
                              ? qt.vendorName
                              : qt.quotationNumber,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Text(
                              CurrencyFormatter.format(
                                qt.total,
                                symbol: symbol,
                              ),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppTheme.brandIndigo,
                              ),
                            ),
                            const SizedBox(width: 8),
                            StatusBadge(label: qt.status),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (!isAwarded)
                    FilledButton.tonal(
                      onPressed: () => p.awardQuotation(qt.id),
                      child: const Text('Award'),
                    ),
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _buildPosTab(ProcurementProvider p, String symbol) {
    final filtered = p.filterAndSortPos(
      query: _searchQuery,
      statusFilter: _poStatusFilter,
      sortBy: _poSort,
    );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionHeader(
          title: 'Purchase Orders (${p.pos.length})',
          subtitle: CurrencyFormatter.format(
            p.totalPoSpendValue,
            symbol: symbol,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildSearchBox('Search PO #, vendor, status...'),
            ),
            const SizedBox(width: 8),
            Badge(
              isLabelVisible: _poStatusFilter != null,
              label: const Text('1'),
              backgroundColor: AppTheme.brandIndigo,
              child: IconButton.outlined(
                tooltip: 'Filter POs',
                style: _toolbarBtnStyle(active: _poStatusFilter != null),
                icon: Icon(
                  Icons.tune_rounded,
                  size: 20,
                  color: _poStatusFilter != null
                      ? AppTheme.brandIndigo
                      : AppTheme.textPrimary,
                ),
                onPressed: () => _openSingleStatusFilter(
                  title: 'Filter Purchase Orders',
                  statuses: p.uniquePoStatuses,
                  current: _poStatusFilter,
                  onApply: (v) => setState(() => _poStatusFilter = v),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.outlined(
              tooltip: 'Sort POs',
              style: _toolbarBtnStyle(),
              icon: const Icon(Icons.sort_rounded, size: 20),
              onPressed: () => _openSortSheet<PoSortField>(
                title: 'Sort Purchase Orders By',
                values: PoSortField.values,
                selected: _poSort,
                labelOf: _poSortLabel,
                onSelected: (v) => setState(() => _poSort = v),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _resultCountRow(
          filtered.length,
          p.pos.length,
          'purchase orders',
          _poSortLabel(_poSort),
        ),
        const SizedBox(height: 12),
        if (filtered.isEmpty)
          const EmptyStateView(
            icon: Icons.assignment_outlined,
            title: 'No purchase orders found',
          )
        else
          ...filtered.map((po) {
            final isReceived = po.status.toLowerCase() == 'received';
            return PremiumSurfaceCard(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          po.poNumber.isNotEmpty
                              ? po.poNumber
                              : 'Purchase Order',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          [
                            if (po.vendorName.isNotEmpty) po.vendorName,
                            if (po.orderDate.isNotEmpty) po.orderDate,
                          ].join(' • '),
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.textMuted,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          CurrencyFormatter.format(po.total, symbol: symbol),
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppTheme.brandIndigo,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isReceived)
                    StatusBadge(label: po.status)
                  else
                    FilledButton.tonal(
                      onPressed: () => p.receivePo(po.id),
                      child: const Text('Receive'),
                    ),
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _buildGrnsTab(ProcurementProvider p) {
    final q = _searchQuery.trim().toLowerCase();
    final filtered = p.grns.where((g) {
      if (q.isEmpty) return true;
      return '${g.grnNumber} ${g.poNumber} ${g.vendorName} ${g.status}'
          .toLowerCase()
          .contains(q);
    }).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionHeader(title: 'Goods Receipt Notes (${p.grns.length})'),
        const SizedBox(height: 12),
        _buildSearchBox('Search GRN #, PO #, vendor...'),
        const SizedBox(height: 12),
        if (filtered.isEmpty)
          const EmptyStateView(
            icon: Icons.inventory_2_outlined,
            title: 'No GRNs recorded',
          )
        else
          ...filtered.map(
            (g) => PremiumSurfaceCard(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          g.grnNumber.isNotEmpty ? g.grnNumber : 'GRN',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          [
                            if (g.poNumber.isNotEmpty) 'PO: ${g.poNumber}',
                            if (g.vendorName.isNotEmpty) g.vendorName,
                            if (g.receivedDate.isNotEmpty) g.receivedDate,
                          ].join(' • '),
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  StatusBadge(label: g.status),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildBillsTab(ProcurementProvider p) {
    final q = _searchQuery.trim().toLowerCase();
    final filtered = q.isEmpty
        ? p.bills
        : p.bills
            .where((b) =>
                b.values.any((v) => v.toString().toLowerCase().contains(q)))
            .toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionHeader(
          title: 'Procurement Bills (${p.bills.length})',
          subtitle: '${p.unpaidBillsCount} unpaid',
        ),
        const SizedBox(height: 12),
        _buildSearchBox('Search bills by number or vendor...'),
        const SizedBox(height: 12),
        if (filtered.isEmpty)
          const EmptyStateView(
            icon: Icons.receipt_outlined,
            title: 'No procurement bills found',
          )
        else
          ...filtered.map((bill) {
            final id = (bill['id'] ?? bill['_id'] ?? '').toString();
            final status = (bill['status'] ?? '').toString();
            return GenericRecordCard(
              record: bill,
              icon: Icons.receipt_long_rounded,
              titleKeys: const ['billNumber', 'vendorName', 'id'],
              subtitleKeys: const ['total', 'amount', 'dueDate'],
              trailing: status.toLowerCase() == 'paid'
                  ? StatusBadge(label: status)
                  : FilledButton.tonal(
                      onPressed:
                          id.isEmpty ? null : () => p.payProcurementBill(id),
                      child: const Text('Pay'),
                    ),
            );
          }),
      ],
    );
  }

  // ===========================================================================
  // FILTER & SORT SHEETS
  // ===========================================================================
  Future<void> _openVendorFilterSheet(ProcurementProvider p) async {
    String? tempCat = _vendorCategoryFilter;
    String? tempStatus = _vendorStatusFilter;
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
                          'Filter Vendors',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => setModalState(() {
                          tempCat = null;
                          tempStatus = null;
                        }),
                        child: const Text('Reset All'),
                      ),
                    ],
                  ),
                  if (p.uniqueVendorCategories.isNotEmpty) ...[
                    const SizedBox(height: 12),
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
                          selected: tempCat == null,
                          onSelected: (_) =>
                              setModalState(() => tempCat = null),
                        ),
                        ...p.uniqueVendorCategories.map(
                          (c) => ChoiceChip(
                            label: Text(c),
                            selected: tempCat == c,
                            onSelected: (_) => setModalState(() => tempCat = c),
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (p.uniqueVendorStatuses.isNotEmpty) ...[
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
                        ...p.uniqueVendorStatuses.map(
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
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton(
                      onPressed: () {
                        setState(() {
                          _vendorCategoryFilter = tempCat;
                          _vendorStatusFilter = tempStatus;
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

  Future<void> _openSingleStatusFilter({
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
            width: 114,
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
