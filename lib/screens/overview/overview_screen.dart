import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/rbac/rbac_policy.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/assets_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/crm_sales_provider.dart';
import '../../providers/finance_provider.dart';
import '../../providers/hrms_provider.dart';
import '../../providers/notification_provider.dart';
import '../../providers/procurement_provider.dart';
import '../../providers/projects_provider.dart';
import '../../providers/reimbursement_provider.dart';
import '../../widgets/common_widgets.dart';

class OverviewScreen extends StatefulWidget {
  const OverviewScreen({super.key, required this.onNavigateModule});

  final ValueChanged<String> onNavigateModule;

  @override
  State<OverviewScreen> createState() => _OverviewScreenState();
}

class _OverviewScreenState extends State<OverviewScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    final auth = context.read<AuthProvider>();
    if (!auth.canAccessModule(RbacPolicy.modOverview)) return;

    final futures = <Future<void>>[
      context.read<NotificationProvider>().fetchNotifications(silent: true),
    ];

    if (auth.canAccessModule(RbacPolicy.modHr)) {
      final hrms = context.read<HrmsProvider>();
      if (auth.canAccessHrTab(RbacPolicy.hrTabEmployees)) {
        futures.add(hrms.fetchEmployees());
      }
      futures.add(hrms.fetchLeaves());
      futures.add(context.read<ReimbursementProvider>().fetchClaims());
    }
    if (auth.canAccessModule(RbacPolicy.modProjects)) {
      futures.add(context.read<ProjectsProvider>().fetchProjects());
      futures.add(context.read<ProjectsProvider>().fetchTasks());
    }
    if (auth.canViewAllFinancialTransactions &&
        auth.canAccessModule(RbacPolicy.modFinance)) {
      futures.add(context.read<FinanceProvider>().fetchAllFinance());
    }
    if (auth.canAccessModule(RbacPolicy.modAssets)) {
      futures.add(context.read<AssetsProvider>().fetchAllAssets());
    }
    if (auth.canAccessModule(RbacPolicy.modProcurement)) {
      futures.add(context.read<ProcurementProvider>().fetchAllProcurement());
    }
    if (auth.canAccessModule(RbacPolicy.modCrm)) {
      futures.add(context.read<CrmSalesProvider>().fetchLeads());
    }
    if (auth.canAccessModule(RbacPolicy.modSales)) {
      futures.add(context.read<CrmSalesProvider>().fetchSalesAll());
    }

    await Future.wait(futures);
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (!auth.canAccessModule(RbacPolicy.modOverview)) {
      return const AccessRestrictedView(
        message: 'Access Restricted',
        detail: 'Executive Overview is not enabled for your role.',
      );
    }

    final symbol = auth.orgProfile.currencySymbol;
    final hrms = context.watch<HrmsProvider>();
    final reim = context.watch<ReimbursementProvider>();
    final projects = context.watch<ProjectsProvider>();
    final finance = context.watch<FinanceProvider>();
    final assets = context.watch<AssetsProvider>();
    final crm = context.watch<CrmSalesProvider>();
    final procurement = context.watch<ProcurementProvider>();
    final notifs = context.watch<NotificationProvider>();

    // Cross-module computed executive summaries (live API data only)
    final totalInvoiced =
        finance.invoices.fold<double>(0, (s, i) => s + i.total);
    final totalVendorBills =
        finance.vendorBills.fold<double>(0, (s, b) => s + b.amount);
    final totalPipeline = crm.leads.fold<double>(0, (s, l) => s + l.value);
    final avgProjectProgress = projects.projects.isEmpty
        ? 0.0
        : projects.projects.fold<double>(0, (s, p) => s + p.progress) /
            projects.projects.length;
    final pendingLeaves = hrms.leaves.where((l) => l.isPending).length;
    final pendingReim =
        reim.claims.where((c) => c.isPendingHr || c.isHrApproved).length;

    final cards = <Widget>[];
    if (auth.canViewAllFinancialTransactions &&
        auth.canAccessModule(RbacPolicy.modFinance)) {
      cards.add(MetricCard(
        label: 'Invoiced Revenue',
        value: CurrencyFormatter.format(totalInvoiced, symbol: symbol),
        icon: Icons.account_balance_wallet_rounded,
        accentColor: AppTheme.accentEmerald,
        subtitle: '${finance.invoices.length} invoices',
        onTap: () => widget.onNavigateModule(RbacPolicy.modFinance),
      ));
      cards.add(MetricCard(
        label: 'Vendor Payables',
        value: CurrencyFormatter.format(totalVendorBills, symbol: symbol),
        icon: Icons.receipt_rounded,
        accentColor: AppTheme.accentAmber,
        subtitle: '${finance.vendorBills.length} bills',
        onTap: () => widget.onNavigateModule(RbacPolicy.modFinance),
      ));
    }

    if (auth.canAccessModule(RbacPolicy.modAssets)) {
      cards.add(MetricCard(
        label: 'Asset Portfolio',
        value: CurrencyFormatter.format(assets.totalBookValue, symbol: symbol),
        icon: Icons.devices_rounded,
        accentColor: AppTheme.brandIndigo,
        subtitle: '${assets.totalAssetsCount} total assets',
        onTap: () => widget.onNavigateModule(RbacPolicy.modAssets),
      ));
    }

    if (auth.canAccessModule(RbacPolicy.modProjects)) {
      cards.add(MetricCard(
        label: 'Projects',
        value: '${projects.projects.length}',
        icon: Icons.workspaces_rounded,
        accentColor: AppTheme.brandCobalt,
        subtitle:
            '${avgProjectProgress.round()}% avg • ${projects.tasks.length} tasks',
        onTap: () => widget.onNavigateModule(RbacPolicy.modProjects),
      ));
    }

    if (auth.canAccessModule(RbacPolicy.modHr)) {
      if (auth.canAccessHrTab(RbacPolicy.hrTabEmployees)) {
        cards.add(MetricCard(
          label: 'Workforce',
          value: '${hrms.employees.length}',
          icon: Icons.people_rounded,
          accentColor: AppTheme.accentViolet,
          subtitle: '$pendingLeaves pending leaves',
          onTap: () => widget.onNavigateModule(RbacPolicy.modHr),
        ));
      }
      cards.add(MetricCard(
        label: 'Reimbursements',
        value: '$pendingReim',
        icon: Icons.receipt_long_rounded,
        accentColor: AppTheme.accentRose,
        subtitle: '${reim.claims.length} total claims',
        onTap: () => widget.onNavigateModule(RbacPolicy.modHr),
      ));
    }

    if (auth.canAccessModule(RbacPolicy.modCrm)) {
      cards.add(MetricCard(
        label: 'CRM Pipeline',
        value: CurrencyFormatter.format(totalPipeline, symbol: symbol),
        icon: Icons.leaderboard_rounded,
        accentColor: AppTheme.accentAmber,
        subtitle: '${crm.leads.length} active leads',
        onTap: () => widget.onNavigateModule(RbacPolicy.modCrm),
      ));
    }

    if (auth.canAccessModule(RbacPolicy.modProcurement)) {
      cards.add(MetricCard(
        label: 'Procurement',
        value: '${procurement.pos.length} POs',
        icon: Icons.shopping_cart_rounded,
        accentColor: AppTheme.accentCyan,
        subtitle: '${procurement.vendors.length} centralized vendors',
        onTap: () => widget.onNavigateModule(RbacPolicy.modProcurement),
      ));
    }

    cards.add(MetricCard(
      label: 'Unread Alerts',
      value: '${notifs.unreadCount}',
      icon: Icons.notifications_active_rounded,
      accentColor: AppTheme.accentRose,
      subtitle: '${notifs.notifications.length} total alerts',
    ));

    final quickActions = auth.allowedModules
        .where((m) => m != RbacPolicy.modOverview)
        .toList();

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          FadeSlideIn(
            child: GradientHeroBanner(
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(2.5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.4),
                        width: 1.5,
                      ),
                    ),
                    child: CircleAvatar(
                      radius: 26,
                      backgroundColor: Colors.white.withValues(alpha: 0.16),
                      child: Text(
                        (auth.user?.name.isNotEmpty == true
                                ? auth.user!.name[0]
                                : 'U')
                            .toUpperCase(),
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 20,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${_greeting()} • Executive Overview',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: Colors.white.withValues(alpha: 0.8),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          auth.user?.name ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 18,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            _heroChip(auth.canonicalRole),
                            if (auth.user?.department.isNotEmpty == true)
                              _heroChip(auth.user!.department),
                            _heroChip(
                              '${auth.orgProfile.currency} (${auth.orgProfile.currencySymbol})',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 22),
          const SectionHeader(
            title: 'Executive KPIs',
            subtitle: 'Live cross-module totals synchronized from YBOS',
          ),
          const SizedBox(height: 12),
          FadeSlideIn(
            duration: const Duration(milliseconds: 400),
            child: GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 220,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                mainAxisExtent: 126,
              ),
              itemCount: cards.length,
              itemBuilder: (_, i) => cards[i],
            ),
          ),
          const SizedBox(height: 24),
          const SectionHeader(
            title: 'Authorized Workspaces',
            subtitle: 'Tap any module to open its summary and controls',
          ),
          const SizedBox(height: 12),
          FadeSlideIn(
            duration: const Duration(milliseconds: 460),
            child: GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                mainAxisExtent: 64,
              ),
              itemCount: quickActions.length,
              itemBuilder: (_, i) {
                final moduleId = quickActions[i];
                final meta = _moduleMeta(moduleId);
                return PremiumSurfaceCard(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  onTap: () => widget.onNavigateModule(moduleId),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: meta.$3.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(meta.$2, size: 18, color: meta.$3),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          meta.$1,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: AppTheme.textMuted,
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  Widget _heroChip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  (String, IconData, Color) _moduleMeta(String id) {
    return switch (id) {
      RbacPolicy.modHr => ('HR & ESS', Icons.badge_rounded, AppTheme.accentViolet),
      RbacPolicy.modCrm => ('CRM', Icons.leaderboard_rounded, AppTheme.accentAmber),
      RbacPolicy.modCustomers => ('Customers', Icons.groups_rounded, AppTheme.accentCyan),
      RbacPolicy.modProjects => ('Projects', Icons.workspaces_rounded, AppTheme.brandCobalt),
      RbacPolicy.modFinance => ('Finance', Icons.account_balance_rounded, AppTheme.accentEmerald),
      RbacPolicy.modAssets => ('Assets', Icons.devices_rounded, AppTheme.brandIndigo),
      RbacPolicy.modSales => ('Sales', Icons.point_of_sale_rounded, AppTheme.accentEmerald),
      RbacPolicy.modProcurement => ('Procurement', Icons.shopping_cart_rounded, AppTheme.accentAmber),
      RbacPolicy.modVendors => ('Vendors', Icons.storefront_rounded, AppTheme.accentCyan),
      RbacPolicy.modConfig => ('Configs', Icons.tune_rounded, AppTheme.textSecondary),
      RbacPolicy.modReports => ('Reports', Icons.analytics_rounded, AppTheme.accentViolet),
      RbacPolicy.modAi => ('AI Copilot', Icons.auto_awesome_rounded, AppTheme.accentViolet),
      RbacPolicy.modSettings => ('Settings', Icons.settings_rounded, AppTheme.textSecondary),
      _ => (id, Icons.apps_rounded, AppTheme.brandIndigo),
    };
  }
}
