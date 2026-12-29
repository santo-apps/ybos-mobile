import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../models/asset_model.dart';
import '../../providers/assets_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/procurement_provider.dart';
import '../../widgets/common_widgets.dart';

class AssetsScreen extends StatefulWidget {
  const AssetsScreen({super.key});

  @override
  State<AssetsScreen> createState() => _AssetsScreenState();
}

class _AssetsScreenState extends State<AssetsScreen> {
  int _tabIndex = 0;
  bool _showSummary = true;

  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';
  String? _statusFilter;
  String? _categoryFilter;
  String? _locationFilter;
  AssetSortField _sortBy = AssetSortField.nameAsc;

  static const _tabs = [
    'Inventory',
    'Assignments',
    'Locations',
    'Maintenance',
    'Licenses',
    'Warranties',
    'Depreciation',
    'Vendors (Central)',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AssetsProvider>().fetchAllAssets();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  int get _activeFilterCount {
    var count = 0;
    if (_statusFilter != null) count++;
    if (_categoryFilter != null) count++;
    if (_locationFilter != null) count++;
    return count;
  }

  void _clearAllFilters() {
    setState(() {
      _searchCtrl.clear();
      _searchQuery = '';
      _statusFilter = null;
      _categoryFilter = null;
      _locationFilter = null;
    });
  }

  String _sortLabel(AssetSortField field) {
    return switch (field) {
      AssetSortField.nameAsc => 'Name (A → Z)',
      AssetSortField.nameDesc => 'Name (Z → A)',
      AssetSortField.valueHighToLow => 'Book Value (High → Low)',
      AssetSortField.valueLowToHigh => 'Book Value (Low → High)',
      AssetSortField.purchaseDateNewest => 'Acquired (Newest)',
      AssetSortField.purchaseDateOldest => 'Acquired (Oldest)',
      AssetSortField.statusAsc => 'Status (A → Z)',
    };
  }

  IconData _categoryIcon(String category) {
    final c = category.toLowerCase();
    if (c.contains('laptop') || c.contains('computer') || c.contains('mac')) {
      return Icons.laptop_mac_rounded;
    }
    if (c.contains('phone') || c.contains('mobile') || c.contains('tablet')) {
      return Icons.smartphone_rounded;
    }
    if (c.contains('monitor') || c.contains('display')) {
      return Icons.monitor_rounded;
    }
    if (c.contains('server') || c.contains('network') || c.contains('it')) {
      return Icons.dns_rounded;
    }
    if (c.contains('furniture') || c.contains('office') || c.contains('desk')) {
      return Icons.chair_outlined;
    }
    if (c.contains('vehicle') || c.contains('fleet') || c.contains('car')) {
      return Icons.directions_car_outlined;
    }
    if (c.contains('software') || c.contains('license')) {
      return Icons.vpn_key_outlined;
    }
    return Icons.devices_other_rounded;
  }

  Future<void> _openFilterSheet(AssetsProvider provider) async {
    String? tempStatus = _statusFilter;
    String? tempCategory = _categoryFilter;
    String? tempLocation = _locationFilter;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppTheme.cardBorder,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Filter Assets',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              setModalState(() {
                                tempStatus = null;
                                tempCategory = null;
                                tempLocation = null;
                              });
                            },
                            child: const Text('Reset All'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Status',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (provider.uniqueStatuses.isEmpty)
                        const Text(
                          'No statuses available',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.textMuted,
                          ),
                        )
                      else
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
                            ...provider.uniqueStatuses.map(
                              (s) => ChoiceChip(
                                label: Text(s.replaceAll('_', ' ')),
                                selected: tempStatus == s,
                                onSelected: (_) =>
                                    setModalState(() => tempStatus = s),
                              ),
                            ),
                          ],
                        ),
                      const SizedBox(height: 16),
                      const Text(
                        'Category',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (provider.uniqueCategories.isEmpty)
                        const Text(
                          'No categories available',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.textMuted,
                          ),
                        )
                      else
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
                            ...provider.uniqueCategories.map(
                              (c) => ChoiceChip(
                                label: Text(c),
                                selected: tempCategory == c,
                                onSelected: (_) =>
                                    setModalState(() => tempCategory = c),
                              ),
                            ),
                          ],
                        ),
                      const SizedBox(height: 16),
                      const Text(
                        'Location',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (provider.uniqueLocations.isEmpty)
                        const Text(
                          'No locations available',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.textMuted,
                          ),
                        )
                      else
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
                            ...provider.uniqueLocations.map(
                              (loc) => ChoiceChip(
                                label: Text(loc),
                                selected: tempLocation == loc,
                                onSelected: (_) =>
                                    setModalState(() => tempLocation = loc),
                              ),
                            ),
                          ],
                        ),
                      const SizedBox(height: 22),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: FilledButton(
                          onPressed: () {
                            setState(() {
                              _statusFilter = tempStatus;
                              _categoryFilter = tempCategory;
                              _locationFilter = tempLocation;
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
            );
          },
        );
      },
    );
  }

  Future<void> _openSortSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppTheme.cardBorder,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Sort Assets By',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  ...AssetSortField.values.map((option) {
                    final selected = option == _sortBy;
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      leading: Icon(
                        selected
                            ? Icons.radio_button_checked_rounded
                            : Icons.radio_button_off_rounded,
                        color: selected
                            ? AppTheme.brandIndigo
                            : AppTheme.textMuted,
                      ),
                      title: Text(
                        _sortLabel(option),
                        style: TextStyle(
                          fontWeight:
                              selected ? FontWeight.w600 : FontWeight.w500,
                          color: selected
                              ? AppTheme.brandIndigo
                              : AppTheme.textPrimary,
                        ),
                      ),
                      onTap: () {
                        setState(() => _sortBy = option);
                        Navigator.of(ctx).pop();
                      },
                    );
                  }),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _openAssetDetail(AssetModel asset, String symbol) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.72,
          minChildSize: 0.5,
          maxChildSize: 0.92,
          expand: false,
          builder: (ctx, scrollCtrl) {
            return ListView(
              controller: scrollCtrl,
              padding: const EdgeInsets.all(20),
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppTheme.cardBorder,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.brandIndigo.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        _categoryIcon(asset.category),
                        size: 24,
                        color: AppTheme.brandIndigo,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            asset.name.isNotEmpty ? asset.name : asset.assetTag,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (asset.assetTag.isNotEmpty)
                            Text(
                              asset.assetTag,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.textMuted,
                              ),
                            ),
                        ],
                      ),
                    ),
                    StatusBadge(label: asset.status),
                  ],
                ),
                const SizedBox(height: 16),
                // Financial Valuation Snapshot
                Row(
                  children: [
                    Expanded(
                      child: _detailStatTile(
                        'Book Value',
                        CurrencyFormatter.format(
                          asset.effectiveBookValue,
                          symbol: symbol,
                        ),
                        AppTheme.accentEmerald,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _detailStatTile(
                        'Purchase Cost',
                        CurrencyFormatter.format(
                          asset.purchaseValue,
                          symbol: symbol,
                        ),
                        AppTheme.brandIndigo,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                PremiumSurfaceCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      _specRow('Category', asset.category),
                      _specRow('Custodian', asset.custodianName),
                      _specRow('Location', asset.location),
                      _specRow('Department', asset.department),
                      _specRow('Vendor', asset.vendorName),
                      _specRow('Manufacturer', asset.manufacturer),
                      _specRow('Model', asset.model),
                      _specRow('Serial Number', asset.serialNumber),
                      _specRow('Purchase Date', asset.purchaseDate),
                      _specRow('Warranty Expiry', asset.warrantyExpiry),
                      _specRow('Condition', asset.condition),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    FilledButton.icon(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        _showTransferDialog(asset);
                      },
                      icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                      label: const Text('Transfer'),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () async {
                        Navigator.of(ctx).pop();
                        await context.read<AssetsProvider>().returnAsset({
                          'assetId': asset.id,
                        });
                      },
                      icon: const Icon(Icons.assignment_return_outlined, size: 18),
                      label: const Text('Return to Stock'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        _showMaintenanceDialog(asset);
                      },
                      icon: const Icon(Icons.build_outlined, size: 18),
                      label: const Text('Log Maintenance'),
                    ),
                  ],
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _detailStatTile(String label, String value, Color accent) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 11.5, color: AppTheme.textMuted),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: accent,
              ),
            ),
          ),
        ],
      ),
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
            width: 120,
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

  Future<void> _showTransferDialog(AssetModel asset) async {
    final custodianCtrl = TextEditingController();
    final locationCtrl = TextEditingController(text: asset.location);
    final notesCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Transfer ${asset.name}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: custodianCtrl,
                decoration:
                    const InputDecoration(labelText: 'New Custodian Name *'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: locationCtrl,
                decoration: const InputDecoration(labelText: 'Target Location'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: notesCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Transfer Notes'),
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
              if (custodianCtrl.text.trim().isEmpty) return;
              final ok = await context.read<AssetsProvider>().transferAsset({
                'assetId': asset.id,
                'custodianName': custodianCtrl.text.trim(),
                'location': locationCtrl.text.trim(),
                'notes': notesCtrl.text.trim(),
              });
              if (ok && ctx.mounted) Navigator.of(ctx).pop();
            },
            child: const Text('Transfer'),
          ),
        ],
      ),
    );
  }

  Future<void> _showMaintenanceDialog(AssetModel asset) async {
    final issueCtrl = TextEditingController();
    final costCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Maintenance • ${asset.name}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: issueCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Maintenance Description *',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: costCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Estimated Cost'),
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
              if (issueCtrl.text.trim().isEmpty) return;
              final ok =
                  await context.read<AssetsProvider>().createMaintenance({
                'assetId': asset.id,
                'assetName': asset.name,
                'description': issueCtrl.text.trim(),
                'cost': double.tryParse(costCtrl.text.trim()) ?? 0,
              });
              if (ok && ctx.mounted) Navigator.of(ctx).pop();
            },
            child: const Text('Log'),
          ),
        ],
      ),
    );
  }

  List<Map<String, dynamic>> _filterMapRecords(
    List<Map<String, dynamic>> records,
  ) {
    final q = _searchQuery.trim().toLowerCase();
    if (q.isEmpty) return records;
    return records
        .where((r) => r.values.any((v) => v.toString().toLowerCase().contains(q)))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final assets = context.watch<AssetsProvider>();
    final symbol = context.watch<AuthProvider>().orgProfile.currencySymbol;
    // Centralized vendors sourced from ProcurementProvider (single source of truth)
    final centralizedVendors = context.watch<ProcurementProvider>().vendors;

    final filteredAssets = assets.filterAndSortAssets(
      query: _searchQuery,
      statusFilter: _statusFilter,
      categoryFilter: _categoryFilter,
      locationFilter: _locationFilter,
      sortBy: _sortBy,
    );

    return Column(
      children: [
        PremiumTabBar(
          labels: _tabs,
          selectedIndex: _tabIndex,
          onSelected: (i) => setState(() => _tabIndex = i),
        ),
        const Divider(height: 1),
        if (assets.errorMessage != null)
          ErrorBanner(
            message: assets.errorMessage!,
            isForbidden: assets.isForbidden,
            onDismiss: assets.clearError,
          ),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            switchInCurve: Curves.easeOutCubic,
            child: KeyedSubtree(
              key: ValueKey(_tabIndex),
              child: RefreshIndicator(
                onRefresh: assets.fetchAllAssets,
                child: switch (_tabIndex) {
                  0 => _buildInventoryTab(assets, filteredAssets, symbol),
                  1 => _buildSearchableMapTab(
                      assets.assignments,
                      Icons.assignment_ind_outlined,
                      'No custodian assignments found',
                      'Asset custodian assignments',
                    ),
                  2 => _buildSearchableMapTab(
                      assets.locations,
                      Icons.location_on_outlined,
                      'No asset locations found',
                      'Offices & storage locations',
                    ),
                  3 => _buildSearchableMapTab(
                      assets.maintenance,
                      Icons.build_outlined,
                      'No maintenance logs found',
                      'Scheduled & completed maintenance',
                    ),
                  4 => _buildSearchableMapTab(
                      assets.licenses,
                      Icons.vpn_key_outlined,
                      'No software licenses found',
                      'Software subscriptions & keys',
                    ),
                  5 => _buildSearchableMapTab(
                      assets.warranties,
                      Icons.verified_user_outlined,
                      'No warranties tracked',
                      'Vendor warranty coverage',
                    ),
                  6 => _buildSearchableMapTab(
                      assets.depreciation,
                      Icons.trending_down_rounded,
                      'No depreciation schedules found',
                      'Asset depreciation ledger',
                    ),
                  7 => _buildCentralVendorsTab(centralizedVendors),
                  _ => const SizedBox.shrink(),
                },
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInventoryTab(
    AssetsProvider assets,
    List<AssetModel> filteredAssets,
    String symbol,
  ) {
    if (assets.isLoading && assets.assets.isEmpty) {
      return const ShimmerListPlaceholder(itemCount: 5);
    }

    final utilPct = (assets.utilizationRate * 100).round();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // --- Summary Header & Collapsible Toggle ---
        SectionHeader(
          title: 'Assets Summary',
          subtitle: 'Live portfolio valuation & utilization',
          trailing: TextButton.icon(
            onPressed: () => setState(() => _showSummary = !_showSummary),
            icon: Icon(
              _showSummary
                  ? Icons.keyboard_arrow_up_rounded
                  : Icons.keyboard_arrow_down_rounded,
              size: 18,
            ),
            label: Text(_showSummary ? 'Hide' : 'Show'),
          ),
        ),
        AnimatedCrossFade(
          duration: const Duration(milliseconds: 240),
          crossFadeState: _showSummary
              ? CrossFadeState.showFirst
              : CrossFadeState.showSecond,
          secondChild: const SizedBox(height: 6),
          firstChild: Column(
            children: [
              const SizedBox(height: 10),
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
                                  'Total Net Book Value',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.white.withValues(alpha: 0.78),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    CurrencyFormatter.format(
                                      assets.totalBookValue,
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
                              '$utilPct% Utilized',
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
                          value: assets.utilizationRate.clamp(0.0, 1.0),
                          backgroundColor: Colors.white.withValues(alpha: 0.18),
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            Color(0xFF34D399),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: _heroSubMetric(
                              'Purchase Cost',
                              CurrencyFormatter.format(
                                assets.totalPurchaseValue,
                                symbol: symbol,
                              ),
                            ),
                          ),
                          Expanded(
                            child: _heroSubMetric(
                              'Depreciation',
                              CurrencyFormatter.format(
                                assets.totalDepreciationValue,
                                symbol: symbol,
                              ),
                            ),
                          ),
                          Expanded(
                            child: _heroSubMetric(
                              'Licenses / War.',
                              '${assets.licenses.length} / ${assets.warranties.length}',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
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
                  mainAxisExtent: 116,
                ),
                children: [
                  MetricCard(
                    label: 'Total Assets',
                    value: '${assets.totalAssetsCount}',
                    icon: Icons.devices_rounded,
                    accentColor: AppTheme.brandIndigo,
                    subtitle: '${assets.uniqueCategories.length} categories',
                    onTap: _clearAllFilters,
                  ),
                  MetricCard(
                    label: 'Assigned',
                    value: '${assets.assignedAssetsCount}',
                    icon: Icons.person_pin_circle_rounded,
                    accentColor: AppTheme.accentEmerald,
                    subtitle: '$utilPct% in active use',
                  ),
                  MetricCard(
                    label: 'Available',
                    value: '${assets.availableAssetsCount}',
                    icon: Icons.inventory_2_rounded,
                    accentColor: AppTheme.accentCyan,
                    subtitle: 'Ready to assign',
                  ),
                  MetricCard(
                    label: 'Maintenance',
                    value: '${assets.inMaintenanceCount}',
                    icon: Icons.build_circle_rounded,
                    accentColor: AppTheme.accentAmber,
                    subtitle: '${assets.maintenance.length} service logs',
                  ),
                ],
              ),
              const SizedBox(height: 18),
            ],
          ),
        ),

        // --- Search, Filter & Sort Toolbar ---
        _buildSearchFilterSortBar(assets),
        const SizedBox(height: 10),

        // Active Filter Pills & Result Counter
        Row(
          children: [
            Expanded(
              child: Text(
                'Showing ${filteredAssets.length} of ${assets.totalAssetsCount} assets',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textMuted,
                ),
              ),
            ),
            Text(
              _sortLabel(_sortBy),
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AppTheme.brandIndigo,
              ),
            ),
          ],
        ),
        if (_activeFilterCount > 0 || _searchQuery.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              if (_statusFilter != null)
                InputChip(
                  label: Text('Status: ${_statusFilter!.replaceAll('_', ' ')}'),
                  onDeleted: () => setState(() => _statusFilter = null),
                ),
              if (_categoryFilter != null)
                InputChip(
                  label: Text('Category: $_categoryFilter'),
                  onDeleted: () => setState(() => _categoryFilter = null),
                ),
              if (_locationFilter != null)
                InputChip(
                  label: Text('Location: $_locationFilter'),
                  onDeleted: () => setState(() => _locationFilter = null),
                ),
              ActionChip(
                label: const Text('Clear all'),
                avatar: const Icon(Icons.close_rounded, size: 14),
                onPressed: _clearAllFilters,
              ),
            ],
          ),
        ],
        const SizedBox(height: 12),

        // --- Asset Inventory List ---
        if (filteredAssets.isEmpty)
          EmptyStateView(
            icon: Icons.devices_outlined,
            title: assets.assets.isEmpty
                ? 'No assets in inventory'
                : 'No assets match your filters',
            subtitle: assets.assets.isEmpty
                ? 'Assets returned from /api/assets will appear here.'
                : 'Try adjusting your search query or clearing active filters.',
            actionLabel:
                assets.assets.isNotEmpty ? 'Reset Filters' : null,
            onAction: assets.assets.isNotEmpty ? _clearAllFilters : null,
          )
        else
          ...filteredAssets.map((a) => _buildAssetCard(a, symbol)),
      ],
    );
  }

  Widget _heroSubMetric(String label, String value) {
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

  Widget _buildSearchFilterSortBar(AssetsProvider assets) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _searchCtrl,
            onChanged: (v) => setState(() => _searchQuery = v),
            decoration: InputDecoration(
              hintText: 'Search name, tag, serial, custodian...',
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
          ),
        ),
        const SizedBox(width: 8),
        Badge(
          isLabelVisible: _activeFilterCount > 0,
          label: Text('$_activeFilterCount'),
          backgroundColor: AppTheme.brandIndigo,
          child: IconButton.outlined(
            tooltip: 'Filter',
            style: IconButton.styleFrom(
              backgroundColor: _activeFilterCount > 0
                  ? AppTheme.brandIndigo.withValues(alpha: 0.1)
                  : Colors.white,
              side: BorderSide(
                color: _activeFilterCount > 0
                    ? AppTheme.brandIndigo
                    : AppTheme.cardBorder,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(13),
              ),
              padding: const EdgeInsets.all(12),
            ),
            icon: Icon(
              Icons.tune_rounded,
              size: 20,
              color: _activeFilterCount > 0
                  ? AppTheme.brandIndigo
                  : AppTheme.textPrimary,
            ),
            onPressed: () => _openFilterSheet(assets),
          ),
        ),
        const SizedBox(width: 8),
        IconButton.outlined(
          tooltip: 'Sort',
          style: IconButton.styleFrom(
            backgroundColor: Colors.white,
            side: const BorderSide(color: AppTheme.cardBorder),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(13),
            ),
            padding: const EdgeInsets.all(12),
          ),
          icon: const Icon(
            Icons.sort_rounded,
            size: 20,
            color: AppTheme.textPrimary,
          ),
          onPressed: _openSortSheet,
        ),
      ],
    );
  }

  Widget _buildAssetCard(AssetModel asset, String symbol) {
    final accent = asset.isInMaintenance
        ? AppTheme.accentAmber
        : asset.isAssigned
            ? AppTheme.accentEmerald
            : AppTheme.brandIndigo;

    return FadeSlideIn(
      child: PremiumSurfaceCard(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        onTap: () => _openAssetDetail(asset, symbol),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    _categoryIcon(asset.category),
                    size: 20,
                    color: accent,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        asset.name.isNotEmpty ? asset.name : asset.assetTag,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14.5,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        [
                          if (asset.assetTag.isNotEmpty) asset.assetTag,
                          if (asset.category.isNotEmpty) asset.category,
                          if (asset.serialNumber.isNotEmpty)
                            'SN: ${asset.serialNumber}',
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
                StatusBadge(label: asset.status),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    children: [
                      if (asset.custodianName.isNotEmpty)
                        _metaTag(
                          Icons.person_outline_rounded,
                          asset.custodianName,
                        ),
                      if (asset.location.isNotEmpty)
                        _metaTag(Icons.location_on_outlined, asset.location),
                      if (asset.vendorName.isNotEmpty)
                        _metaTag(Icons.storefront_outlined, asset.vendorName),
                    ],
                  ),
                ),
                if (asset.effectiveBookValue > 0)
                  Text(
                    CurrencyFormatter.format(
                      asset.effectiveBookValue,
                      symbol: symbol,
                    ),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                      color: AppTheme.brandIndigo,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _metaTag(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: AppTheme.textMuted),
        const SizedBox(width: 4),
        Text(
          text,
          style: const TextStyle(
            fontSize: 11.5,
            color: AppTheme.textSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildSearchableMapTab(
    List<Map<String, dynamic>> rawItems,
    IconData icon,
    String emptyTitle,
    String sectionSubtitle,
  ) {
    final items = _filterMapRecords(rawItems);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionHeader(
          title: '${rawItems.length} Records',
          subtitle: sectionSubtitle,
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _searchCtrl,
          onChanged: (v) => setState(() => _searchQuery = v),
          decoration: InputDecoration(
            hintText: 'Search records...',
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
          ),
        ),
        const SizedBox(height: 12),
        if (items.isEmpty)
          EmptyStateView(icon: icon, title: emptyTitle)
        else
          ...items.map((e) => GenericRecordCard(record: e, icon: icon)),
      ],
    );
  }

  Widget _buildCentralVendorsTab(List<dynamic> centralizedVendors) {
    final q = _searchQuery.trim().toLowerCase();
    final filtered = centralizedVendors.where((v) {
      if (q.isEmpty) return true;
      return '${v.name} ${v.category} ${v.email} ${v.status}'
          .toLowerCase()
          .contains(q);
    }).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionHeader(
          title: 'Centralized Vendors (${centralizedVendors.length})',
          subtitle: 'Single source of truth via /api/procurement/vendors',
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _searchCtrl,
          onChanged: (v) => setState(() => _searchQuery = v),
          decoration: const InputDecoration(
            hintText: 'Search centralized vendors...',
            prefixIcon: Icon(Icons.search_rounded, size: 20),
            fillColor: Colors.white,
          ),
        ),
        const SizedBox(height: 12),
        if (filtered.isEmpty)
          const EmptyStateView(
            icon: Icons.storefront_outlined,
            title: 'No centralized vendors found',
            subtitle:
                'Vendors are managed centrally via /api/procurement/vendors.',
          )
        else
          ...filtered.map(
            (v) => PremiumSurfaceCard(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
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
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        if (v.category.isNotEmpty || v.email.isNotEmpty)
                          Text(
                            [
                              if (v.category.isNotEmpty) v.category,
                              if (v.email.isNotEmpty) v.email,
                            ].join(' • '),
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
            ),
          ),
      ],
    );
  }
}
