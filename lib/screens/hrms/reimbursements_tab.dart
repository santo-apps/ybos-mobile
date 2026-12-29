import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../models/reimbursement_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/reimbursement_provider.dart';
import '../../widgets/common_widgets.dart';

class ReimbursementsTab extends StatefulWidget {
  const ReimbursementsTab({super.key});

  @override
  State<ReimbursementsTab> createState() => _ReimbursementsTabState();
}

class _ReimbursementsTabState extends State<ReimbursementsTab> {
  bool _showSummary = true;
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';
  String _stageFilter = 'all';
  String? _categoryFilter;
  ReimbursementSortField _sortBy = ReimbursementSortField.dateNewest;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ReimbursementProvider>().fetchClaims();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  int get _activeFilterCount {
    var count = 0;
    if (_stageFilter != 'all') count++;
    if (_categoryFilter != null) count++;
    return count;
  }

  void _clearFilters() {
    setState(() {
      _searchCtrl.clear();
      _searchQuery = '';
      _stageFilter = 'all';
      _categoryFilter = null;
    });
  }

  String _stageLabel(String code) {
    return switch (code) {
      'pending_hr' => 'Stage 1: HR Review',
      'hr_approved' => 'Stage 2: Finance',
      'settled' => 'Settled',
      'rejected' => 'Rejected',
      _ => 'All Stages',
    };
  }

  String _sortLabel(ReimbursementSortField field) {
    return switch (field) {
      ReimbursementSortField.dateNewest => 'Date (Newest)',
      ReimbursementSortField.dateOldest => 'Date (Oldest)',
      ReimbursementSortField.amountHighToLow => 'Amount (High → Low)',
      ReimbursementSortField.amountLowToHigh => 'Amount (Low → High)',
      ReimbursementSortField.merchantAsc => 'Merchant (A → Z)',
    };
  }

  Future<void> _openFilterSheet(ReimbursementProvider provider) async {
    String tempStage = _stageFilter;
    String? tempCategory = _categoryFilter;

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
                          'Filter Reimbursements',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => setModalState(() {
                          tempStage = 'all';
                          tempCategory = null;
                        }),
                        child: const Text('Reset All'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Approval Stage',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: const [
                      'all',
                      'pending_hr',
                      'hr_approved',
                      'settled',
                      'rejected',
                    ]
                        .map(
                          (st) => ChoiceChip(
                            label: Text(_stageLabel(st)),
                            selected: tempStage == st,
                            onSelected: (_) =>
                                setModalState(() => tempStage = st),
                          ),
                        )
                        .toList(),
                  ),
                  if (provider.uniqueCategories.isNotEmpty) ...[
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
                  ],
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton(
                      onPressed: () {
                        setState(() {
                          _stageFilter = tempStage;
                          _categoryFilter = tempCategory;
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
                  'Sort Claims By',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                ...ReimbursementSortField.values.map((option) {
                  final selected = option == _sortBy;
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
      ),
    );
  }

  Future<void> _showSubmitDialog() async {
    final amountCtrl = TextEditingController();
    final categoryCtrl = TextEditingController(text: 'Travel');
    final merchantCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final dateCtrl = TextEditingController(
      text: DateFormat('yyyy-MM-dd').format(DateTime.now()),
    );
    String? proofBase64;
    String? proofFileName;
    String proofMimeType = 'image/jpeg';

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            Future<void> pickProof() async {
              final picked = await FilePicker.platform.pickFiles(
                withData: true,
                type: FileType.custom,
                allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf', 'webp'],
              );
              if (picked == null || picked.files.isEmpty) return;
              final file = picked.files.first;
              if (file.bytes == null) return;
              final ext = (file.extension ?? '').toLowerCase();
              final mime = switch (ext) {
                'pdf' => 'application/pdf',
                'png' => 'image/png',
                'webp' => 'image/webp',
                _ => 'image/jpeg',
              };
              setDialogState(() {
                proofBase64 = base64Encode(file.bytes!);
                proofFileName = file.name;
                proofMimeType = mime;
              });
            }

            return AlertDialog(
              title: const Text('Submit Reimbursement Claim'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: amountCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Amount *'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: categoryCtrl,
                      decoration: const InputDecoration(labelText: 'Category *'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: merchantCtrl,
                      decoration: const InputDecoration(labelText: 'Merchant *'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: dateCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Expense Date (YYYY-MM-DD)',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: descCtrl,
                      maxLines: 2,
                      decoration:
                          const InputDecoration(labelText: 'Description'),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: pickProof,
                      icon: const Icon(Icons.upload_file_outlined),
                      label: Text(
                        proofFileName != null
                            ? 'Receipt: $proofFileName'
                            : 'Upload Receipt Proof *',
                      ),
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
                    final amount = double.tryParse(amountCtrl.text.trim()) ?? 0;
                    if (amount <= 0 ||
                        categoryCtrl.text.trim().isEmpty ||
                        merchantCtrl.text.trim().isEmpty ||
                        proofBase64 == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Amount (>0), category, merchant, and receipt proof are required.',
                          ),
                        ),
                      );
                      return;
                    }
                    final ok = await context
                        .read<ReimbursementProvider>()
                        .submitClaim(
                          amount: amount,
                          category: categoryCtrl.text.trim(),
                          merchant: merchantCtrl.text.trim(),
                          description: descCtrl.text.trim(),
                          expenseDate: dateCtrl.text.trim(),
                          proofBase64: proofBase64!,
                          proofFileName: proofFileName!,
                          proofMimeType: proofMimeType,
                        );
                    if (ok && ctx.mounted) {
                      Navigator.of(ctx).pop();
                    }
                  },
                  child: const Text('Submit'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _promptReject(
    ReimbursementModel claim, {
    required bool isFinanceStage,
  }) async {
    final reasonCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          isFinanceStage
              ? 'Stage 2: Finance Reject Claim'
              : 'Stage 1: HR Reject Claim',
        ),
        content: TextField(
          controller: reasonCtrl,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Rejection Reason *',
            hintText: 'Provide reason for rejection',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Reject'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final reason = reasonCtrl.text.trim();
    if (reason.isEmpty) return;

    final provider = context.read<ReimbursementProvider>();
    if (isFinanceStage) {
      await provider.financeReject(claim.id, reason: reason);
    } else {
      await provider.hrReject(claim.id, reason: reason);
    }
  }

  Future<void> _viewProof(ReimbursementModel claim) async {
    final proof =
        await context.read<ReimbursementProvider>().fetchProof(claim.id);
    if (!mounted) return;
    if (proof == null || proof.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No receipt proof available.')),
      );
      return;
    }

    final rawData =
        (proof['proofDataUrl'] ?? proof['proofBase64'] ?? proof['dataUrl'] ?? '')
            .toString();
    final mime = (proof['proofMimeType'] ?? claim.proofMimeType).toString();
    Uint8List? imageBytes;
    if (rawData.isNotEmpty && mime.startsWith('image/')) {
      try {
        final b64 = rawData.contains(',') ? rawData.split(',').last : rawData;
        imageBytes = base64Decode(b64);
      } catch (_) {}
    }

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(claim.proofFileName.isNotEmpty
            ? claim.proofFileName
            : 'Receipt Proof'),
        content: imageBytes != null
            ? SingleChildScrollView(child: Image.memory(imageBytes))
            : Text(
                'Attached file: ${proof['proofFileName'] ?? claim.proofFileName}\nType: $mime',
              ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final provider = context.watch<ReimbursementProvider>();
    final currencySymbol = auth.orgProfile.currencySymbol;
    final filtered = provider.filterAndSortClaims(
      query: _searchQuery,
      stageFilter: _stageFilter,
      categoryFilter: _categoryFilter,
      sortBy: _sortBy,
    );

    if (provider.isLoading && provider.claims.isEmpty) {
      return const ShimmerListPlaceholder();
    }

    return RefreshIndicator(
      onRefresh: provider.fetchClaims,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (provider.errorMessage != null) ...[
            ErrorBanner(
              message: provider.errorMessage!,
              isForbidden: provider.isForbidden,
              onDismiss: provider.clearError,
            ),
            const SizedBox(height: 10),
          ],
          SectionHeader(
            title: 'Reimbursements Summary',
            subtitle: auth.isRegularEmployee
                ? 'Your submitted expense claims (receipt proof required)'
                : 'Stage 1 HR Review → Stage 2 Finance Settlement',
            trailing: FilledButton.icon(
              onPressed: _showSubmitDialog,
              icon: const Icon(Icons.add_rounded, size: 17),
              label: const Text('Claim'),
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
                                    'Total Claimed Value',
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
                                        provider.totalClaimedAmount,
                                        symbol: currencySymbol,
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
                            IconButton(
                              tooltip: 'Hide summary',
                              onPressed: () =>
                                  setState(() => _showSummary = false),
                              icon: Icon(
                                Icons.keyboard_arrow_up_rounded,
                                color: Colors.white.withValues(alpha: 0.8),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: _heroStat(
                                'Pending HR (${provider.pendingHrCount})',
                                CurrencyFormatter.format(
                                  provider.pendingHrAmount,
                                  symbol: currencySymbol,
                                ),
                              ),
                            ),
                            Expanded(
                              child: _heroStat(
                                'Awaiting Fin. (${provider.awaitingFinanceCount})',
                                CurrencyFormatter.format(
                                  provider.awaitingFinanceAmount,
                                  symbol: currencySymbol,
                                ),
                              ),
                            ),
                            Expanded(
                              child: _heroStat(
                                'Settled (${provider.settledCount})',
                                CurrencyFormatter.format(
                                  provider.settledAmount,
                                  symbol: currencySymbol,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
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
                    hintText: 'Search merchant, category, claimant...',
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
                  tooltip: 'Filter claims',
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
                  onPressed: () => _openFilterSheet(provider),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.outlined(
                tooltip: 'Sort claims',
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
                  'Showing ${filtered.length} of ${provider.claims.length} claims',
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
                if (_stageFilter != 'all')
                  InputChip(
                    label: Text(_stageLabel(_stageFilter)),
                    onDeleted: () => setState(() => _stageFilter = 'all'),
                  ),
                if (_categoryFilter != null)
                  InputChip(
                    label: Text('Category: $_categoryFilter'),
                    onDeleted: () => setState(() => _categoryFilter = null),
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

          if (filtered.isEmpty)
            EmptyStateView(
              icon: Icons.receipt_long_outlined,
              title: provider.claims.isEmpty
                  ? 'No reimbursement claims'
                  : 'No matching claims found',
              subtitle: provider.claims.isEmpty
                  ? 'Submit an expense claim with receipt proof to start the approval workflow.'
                  : 'Adjust your search or active filters to see more claims.',
              actionLabel:
                  provider.claims.isEmpty ? 'Submit Claim' : 'Reset Filters',
              onAction:
                  provider.claims.isEmpty ? _showSubmitDialog : _clearFilters,
            )
          else
            ...filtered.map((claim) {
              // Stage 1 actions: strictly Top Management OR pure HR roles
              final showStage1Actions =
                  auth.canApproveReimbursementHr && claim.isPendingHr;
              // Stage 2 actions: strictly Top Management OR pure Accounting roles
              // HR-only users NEVER see Stage 2 settle/reject buttons.
              final showStage2Actions =
                  auth.canSettleReimbursementFinance && claim.isHrApproved;
              final canDelete = claim.isPendingHr &&
                  (auth.isAdmin ||
                      claim.employeeId == auth.user?.id ||
                      claim.employeeId == auth.user?.employeeId);

              return FadeSlideIn(
                child: PremiumSurfaceCard(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color:
                                  AppTheme.accentViolet.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.receipt_long_rounded,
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
                                  claim.merchant.isNotEmpty
                                      ? claim.merchant
                                      : claim.category,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  CurrencyFormatter.format(
                                    claim.amount,
                                    symbol: currencySymbol,
                                  ),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 16,
                                    color: AppTheme.brandIndigo,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          StatusBadge(label: claim.stageLabel),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _StageStepper(claim: claim),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 12,
                        runSpacing: 4,
                        children: [
                          if (claim.employeeName.isNotEmpty)
                            Text(
                              'Claimant: ${claim.employeeName}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          if (claim.category.isNotEmpty)
                            Text(
                              'Category: ${claim.category}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          if (claim.expenseDate.isNotEmpty)
                            Text(
                              'Date: ${claim.expenseDate}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                        ],
                      ),
                      if (claim.description.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          claim.description,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                      if (claim.rejectionReason.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Rejection reason: ${claim.rejectionReason}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.accentRose,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (claim.hasProof)
                            OutlinedButton.icon(
                              onPressed: () => _viewProof(claim),
                              icon: const Icon(
                                Icons.attachment_rounded,
                                size: 16,
                              ),
                              label: const Text('Receipt Proof'),
                            ),
                          if (showStage1Actions) ...[
                            FilledButton.tonalIcon(
                              onPressed: () => provider.hrApprove(claim.id),
                              icon: const Icon(Icons.check_rounded, size: 16),
                              label: const Text('HR Approve (Stage 1)'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => _promptReject(
                                claim,
                                isFinanceStage: false,
                              ),
                              icon: const Icon(Icons.close_rounded, size: 16),
                              label: const Text('HR Reject'),
                            ),
                          ],
                          if (showStage2Actions) ...[
                            FilledButton.icon(
                              onPressed: () => provider.financeSettle(claim.id),
                              icon: const Icon(
                                Icons.payments_outlined,
                                size: 16,
                              ),
                              label: const Text('Finance Settle (Stage 2)'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => _promptReject(
                                claim,
                                isFinanceStage: true,
                              ),
                              icon: const Icon(Icons.close_rounded, size: 16),
                              label: const Text('Finance Reject'),
                            ),
                          ],
                          if (canDelete)
                            TextButton.icon(
                              onPressed: () => provider.deleteClaim(claim.id),
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                size: 16,
                              ),
                              label: const Text('Delete'),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _heroStat(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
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

class _StageStepper extends StatelessWidget {
  const _StageStepper({required this.claim});

  final ReimbursementModel claim;

  @override
  Widget build(BuildContext context) {
    final stage1Done = claim.isHrApproved || claim.isSettled;
    final stage2Done = claim.isSettled;
    final rejected = claim.isRejected;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.surfaceBg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          _stepDot('Submitted', true, false),
          _connector(stage1Done || rejected),
          _stepDot('Stage 1: HR', stage1Done, rejected && !stage1Done),
          _connector(stage2Done),
          _stepDot('Stage 2: Finance', stage2Done, rejected && stage1Done),
        ],
      ),
    );
  }

  Widget _stepDot(String label, bool completed, bool rejected) {
    final color = rejected
        ? AppTheme.accentRose
        : completed
            ? AppTheme.accentEmerald
            : AppTheme.textMuted;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          rejected
              ? Icons.cancel_rounded
              : completed
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
          size: 14,
          color: color,
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _connector(bool active) {
    return Expanded(
      child: Container(
        height: 2,
        margin: const EdgeInsets.symmetric(horizontal: 6),
        color: active ? AppTheme.accentEmerald : AppTheme.cardBorder,
      ),
    );
  }
}
