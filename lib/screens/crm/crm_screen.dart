import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../models/crm_models.dart';
import '../../providers/auth_provider.dart';
import '../../providers/crm_sales_provider.dart';
import '../../widgets/common_widgets.dart';

class CrmScreen extends StatefulWidget {
  const CrmScreen({super.key, this.customersOnly = false});

  final bool customersOnly;

  @override
  State<CrmScreen> createState() => _CrmScreenState();
}

class _CrmScreenState extends State<CrmScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';
  String? _stageFilter;
  String? _sourceFilter;
  LeadSortField _sortBy = LeadSortField.valueHighToLow;
  bool _showSummary = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    final crm = context.read<CrmSalesProvider>();
    if (widget.customersOnly) {
      await crm.fetchCustomersSummary();
    } else {
      await Future.wait([
        crm.fetchLeads(),
        crm.fetchCustomersSummary(),
      ]);
    }
  }

  int get _activeFilterCount =>
      (_stageFilter != null ? 1 : 0) + (_sourceFilter != null ? 1 : 0);

  void _clearFilters() {
    _searchCtrl.clear();
    setState(() {
      _searchQuery = '';
      _stageFilter = null;
      _sourceFilter = null;
    });
  }

  String _sortLabel(LeadSortField f) {
    return switch (f) {
      LeadSortField.valueHighToLow => 'Deal Value (High → Low)',
      LeadSortField.valueLowToHigh => 'Deal Value (Low → High)',
      LeadSortField.nameAsc => 'Contact (A → Z)',
      LeadSortField.companyAsc => 'Company (A → Z)',
      LeadSortField.stageAsc => 'Stage (A → Z)',
    };
  }

  Future<void> _showCreateLeadDialog() async {
    final nameCtrl = TextEditingController();
    final companyCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final sourceCtrl = TextEditingController();
    final valueCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New CRM Lead'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Contact Name *'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: companyCtrl,
                decoration: const InputDecoration(labelText: 'Company'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: emailCtrl,
                decoration: const InputDecoration(labelText: 'Email'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: phoneCtrl,
                decoration: const InputDecoration(labelText: 'Phone'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: sourceCtrl,
                decoration: const InputDecoration(labelText: 'Lead Source'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: valueCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Estimated Value'),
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
              final ok = await context.read<CrmSalesProvider>().createLead({
                'name': nameCtrl.text.trim(),
                'company': companyCtrl.text.trim(),
                'email': emailCtrl.text.trim(),
                'phone': phoneCtrl.text.trim(),
                if (sourceCtrl.text.trim().isNotEmpty)
                  'source': sourceCtrl.text.trim(),
                'value': double.tryParse(valueCtrl.text.trim()) ?? 0,
              });
              if (ok && ctx.mounted) Navigator.of(ctx).pop();
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  Future<void> _openFilterSheet(CrmSalesProvider crm) async {
    String? tempStage = _stageFilter;
    String? tempSource = _sourceFilter;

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
                          'Filter Leads',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => setModalState(() {
                          tempStage = null;
                          tempSource = null;
                        }),
                        child: const Text('Reset All'),
                      ),
                    ],
                  ),
                  if (crm.uniqueLeadStages.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    const Text(
                      'Pipeline Stage',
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
                          selected: tempStage == null,
                          onSelected: (_) =>
                              setModalState(() => tempStage = null),
                        ),
                        ...crm.uniqueLeadStages.map(
                          (st) => ChoiceChip(
                            label: Text(st.replaceAll('_', ' ')),
                            selected: tempStage == st,
                            onSelected: (_) =>
                                setModalState(() => tempStage = st),
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (crm.uniqueLeadSources.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    const Text(
                      'Lead Source',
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
                          selected: tempSource == null,
                          onSelected: (_) =>
                              setModalState(() => tempSource = null),
                        ),
                        ...crm.uniqueLeadSources.map(
                          (src) => ChoiceChip(
                            label: Text(src),
                            selected: tempSource == src,
                            onSelected: (_) =>
                                setModalState(() => tempSource = src),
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
                          _stageFilter = tempStage;
                          _sourceFilter = tempSource;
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

  Future<void> _openSortSheet() async {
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
                  'Sort Leads By',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                ...LeadSortField.values.map((option) {
                  final sel = option == _sortBy;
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
                      _sortLabel(option),
                      style: TextStyle(
                        fontWeight: sel ? FontWeight.w600 : FontWeight.w500,
                        color:
                            sel ? AppTheme.brandIndigo : AppTheme.textPrimary,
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
      ),
    );
  }

  Future<void> _openLeadDetail(LeadModel lead, String symbol) async {
    final stageCtrl = TextEditingController(text: lead.stage);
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
                      radius: 24,
                      backgroundColor:
                          AppTheme.accentAmber.withValues(alpha: 0.12),
                      child: Text(
                        (lead.name.isNotEmpty ? lead.name[0] : 'L')
                            .toUpperCase(),
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 18,
                          color: AppTheme.accentAmber,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            lead.name,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (lead.company.isNotEmpty)
                            Text(
                              lead.company,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppTheme.textMuted,
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (lead.stage.isNotEmpty) StatusBadge(label: lead.stage),
                  ],
                ),
                const SizedBox(height: 14),
                PremiumSurfaceCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      _specRow(
                        'Deal Value',
                        CurrencyFormatter.format(lead.value, symbol: symbol),
                      ),
                      _specRow('Email', lead.email),
                      _specRow('Phone', lead.phone),
                      _specRow('Source', lead.source),
                      _specRow('Owner', lead.ownerName),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: stageCtrl,
                        decoration:
                            const InputDecoration(labelText: 'Update Stage'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    FilledButton(
                      onPressed: () async {
                        final nextStage = stageCtrl.text.trim();
                        if (nextStage.isEmpty) return;
                        final ok = await context
                            .read<CrmSalesProvider>()
                            .updateLead(lead.id, {'stage': nextStage});
                        if (ok && ctx.mounted) Navigator.of(ctx).pop();
                      },
                      child: const Text('Update'),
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

  @override
  Widget build(BuildContext context) {
    final crm = context.watch<CrmSalesProvider>();
    final symbol = context.watch<AuthProvider>().orgProfile.currencySymbol;

    if (crm.isForbidden) {
      return AccessRestrictedView(
        message: crm.errorMessage ?? 'Access Restricted',
      );
    }

    if (widget.customersOnly) {
      return _buildCustomersOnlyView(crm);
    }

    final filteredLeads = crm.filterAndSortLeads(
      query: _searchQuery,
      stageFilter: _stageFilter,
      sourceFilter: _sourceFilter,
      sortBy: _sortBy,
    );
    final winPct = (crm.winRate * 100).round();

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (crm.errorMessage != null) ...[
            ErrorBanner(
              message: crm.errorMessage!,
              isForbidden: crm.isForbidden,
              onDismiss: crm.clearError,
            ),
            const SizedBox(height: 10),
          ],
          SectionHeader(
            title: 'CRM Pipeline Summary',
            subtitle: 'Live deal pipeline & lead conversion',
            trailing: FilledButton.icon(
              onPressed: _showCreateLeadDialog,
              icon: const Icon(Icons.add_rounded, size: 17),
              label: const Text('Lead'),
            ),
          ),
          const SizedBox(height: 10),
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 220),
            crossFadeState: _showSummary
                ? CrossFadeState.showFirst
                : CrossFadeState.showSecond,
            secondChild: Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => setState(() => _showSummary = true),
                icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18),
                label: const Text('Show Summary'),
              ),
            ),
            firstChild: Column(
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
                                    'Total Pipeline Value',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color:
                                          Colors.white.withValues(alpha: 0.78),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      CurrencyFormatter.format(
                                        crm.totalPipelineValue,
                                        symbol: symbol,
                                      ),
                                      style: const TextStyle(
                                        fontSize: 26,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              onPressed: () =>
                                  setState(() => _showSummary = false),
                              icon: Icon(
                                Icons.keyboard_arrow_up_rounded,
                                color: Colors.white.withValues(alpha: 0.8),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            minHeight: 6,
                            value: crm.winRate,
                            backgroundColor:
                                Colors.white.withValues(alpha: 0.18),
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              Color(0xFF34D399),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: _heroMetric(
                                'Leads',
                                '${crm.leads.length}',
                              ),
                            ),
                            Expanded(
                              child: _heroMetric(
                                'Won ($winPct%)',
                                CurrencyFormatter.format(
                                  crm.wonPipelineValue,
                                  symbol: symbol,
                                ),
                              ),
                            ),
                            Expanded(
                              child: _heroMetric(
                                'Stages',
                                '${crm.uniqueLeadStages.length}',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (crm.customersSummary.isNotEmpty) ...[
                  PremiumSurfaceCard(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Customers Snapshot',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: crm.customersSummary.entries
                              .where((e) => e.value is num || e.value is String)
                              .map(
                                (e) => Chip(
                                  visualDensity: VisualDensity.compact,
                                  label: Text('${e.key}: ${e.value}'),
                                ),
                              )
                              .toList(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
              ],
            ),
          ),

          // Search, Filter & Sort Toolbar
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (v) => setState(() => _searchQuery = v),
                  decoration: InputDecoration(
                    hintText: 'Search contact, company, stage, owner...',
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
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Badge(
                isLabelVisible: _activeFilterCount > 0,
                label: Text('$_activeFilterCount'),
                backgroundColor: AppTheme.brandIndigo,
                child: IconButton.outlined(
                  tooltip: 'Filter leads',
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
                  onPressed: () => _openFilterSheet(crm),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.outlined(
                tooltip: 'Sort leads',
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: AppTheme.cardBorder),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                  padding: const EdgeInsets.all(12),
                ),
                icon: const Icon(Icons.sort_rounded, size: 20),
                onPressed: _openSortSheet,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Showing ${filteredLeads.length} of ${crm.leads.length} leads',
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
                if (_stageFilter != null)
                  InputChip(
                    label: Text('Stage: $_stageFilter'),
                    onDeleted: () => setState(() => _stageFilter = null),
                  ),
                if (_sourceFilter != null)
                  InputChip(
                    label: Text('Source: $_sourceFilter'),
                    onDeleted: () => setState(() => _sourceFilter = null),
                  ),
                ActionChip(
                  label: const Text('Clear all'),
                  avatar: const Icon(Icons.close_rounded, size: 14),
                  onPressed: _clearFilters,
                ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          if (crm.isLoading && crm.leads.isEmpty)
            const ShimmerListPlaceholder()
          else if (filteredLeads.isEmpty)
            EmptyStateView(
              icon: Icons.leaderboard_outlined,
              title: crm.leads.isEmpty
                  ? 'No leads found'
                  : 'No leads match your filters',
              actionLabel: crm.leads.isEmpty ? 'Add Lead' : 'Reset Filters',
              onAction:
                  crm.leads.isEmpty ? _showCreateLeadDialog : _clearFilters,
            )
          else
            ...filteredLeads.map(
              (lead) => FadeSlideIn(
                child: PremiumSurfaceCard(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  onTap: () => _openLeadDetail(lead, symbol),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppTheme.accentAmber.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.leaderboard_rounded,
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
                              lead.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14.5,
                              ),
                            ),
                            Text(
                              [
                                if (lead.company.isNotEmpty) lead.company,
                                if (lead.source.isNotEmpty) lead.source,
                                if (lead.email.isNotEmpty) lead.email,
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
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          if (lead.value > 0)
                            Text(
                              CurrencyFormatter.format(
                                lead.value,
                                symbol: symbol,
                              ),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                                color: AppTheme.brandIndigo,
                              ),
                            ),
                          if (lead.stage.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            StatusBadge(label: lead.stage),
                          ],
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

  Widget _buildCustomersOnlyView(CrmSalesProvider crm) {
    final entries = crm.customersSummary.entries
        .where((e) => e.value is num || e.value is String)
        .toList();
    return RefreshIndicator(
      onRefresh: crm.fetchCustomersSummary,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const SectionHeader(
            title: 'Customers Overview',
            subtitle: 'Live customer portfolio summary',
          ),
          const SizedBox(height: 12),
          if (crm.isLoading && entries.isEmpty)
            const ShimmerListPlaceholder(itemCount: 3)
          else if (entries.isEmpty)
            const EmptyStateView(
              icon: Icons.groups_outlined,
              title: 'No customer records available',
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                mainAxisExtent: 112,
              ),
              itemCount: entries.length,
              itemBuilder: (_, i) {
                final e = entries[i];
                return MetricCard(
                  label: e.key,
                  value: e.value.toString(),
                  icon: Icons.groups_rounded,
                  accentColor: AppTheme.accentCyan,
                );
              },
            ),
        ],
      ),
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
            width: 106,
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
