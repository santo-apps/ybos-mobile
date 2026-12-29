import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../providers/assets_provider.dart';
import '../../providers/config_provider.dart';
import '../../providers/procurement_provider.dart';
import '../../widgets/common_widgets.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final _queryCtrl = TextEditingController();
  String? _aiInsight;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _queryCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    await Future.wait([
      context.read<ConfigProvider>().fetchComplianceExport(),
      context.read<ProcurementProvider>().fetchReports(),
      context.read<AssetsProvider>().fetchAllAssets(),
    ]);
  }

  Future<void> _generateInsight([String? preset]) async {
    final q = (preset ?? _queryCtrl.text).trim();
    if (q.isEmpty) return;
    if (preset != null) _queryCtrl.text = preset;
    final insight = await context.read<ConfigProvider>().runReportsInsights(q);
    if (mounted && insight != null) {
      setState(() => _aiInsight = insight);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cfg = context.watch<ConfigProvider>();
    final proc = context.watch<ProcurementProvider>();
    final assets = context.watch<AssetsProvider>();

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (cfg.errorMessage != null) ...[
            ErrorBanner(
              message: cfg.errorMessage!,
              isForbidden: cfg.isForbidden,
              onDismiss: cfg.clearError,
            ),
            const SizedBox(height: 10),
          ],
          FadeSlideIn(
            child: GradientHeroBanner(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.auto_awesome_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'AI Reports & Insights',
                          style: TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _queryCtrl,
                          onSubmitted: (_) => _generateInsight(),
                          decoration: const InputDecoration(
                            hintText: 'Ask for operational or compliance insights...',
                            fillColor: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        height: 48,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: AppTheme.brandNavy,
                          ),
                          onPressed: cfg.isLoading ? null : () => _generateInsight(),
                          child: const Text('Analyze'),
                        ),
                      ),
                    ],
                  ),
                  if (_aiInsight != null && _aiInsight!.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Text(
                        _aiInsight!,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          _reportSection(
            'Compliance Export',
            cfg.complianceExport,
            Icons.verified_rounded,
            AppTheme.accentEmerald,
          ),
          const SizedBox(height: 14),
          _reportSection(
            'Procurement Reports',
            proc.reports,
            Icons.shopping_cart_rounded,
            AppTheme.accentAmber,
          ),
          const SizedBox(height: 14),
          _reportSection(
            'Asset Reports',
            assets.reports,
            Icons.devices_rounded,
            AppTheme.brandIndigo,
          ),
        ],
      ),
    );
  }

  Widget _reportSection(
    String title,
    Map<String, dynamic> data,
    IconData icon,
    Color accent,
  ) {
    final entries = data.entries
        .where((e) => e.value is num || e.value is String || e.value is bool)
        .toList();
    return FadeSlideIn(
      child: PremiumSurfaceCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 18, color: accent),
                ),
                const SizedBox(width: 10),
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (entries.isEmpty)
              const Text(
                'No summary metrics returned.',
                style: TextStyle(color: AppTheme.textMuted, fontSize: 13),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: entries
                    .map((e) => Chip(label: Text('${e.key}: ${e.value}')))
                    .toList(),
              ),
          ],
        ),
      ),
    );
  }
}
