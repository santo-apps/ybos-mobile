import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/rbac/rbac_policy.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/notification_provider.dart';
import '../../widgets/common_widgets.dart';
import '../ai/ai_copilot_screen.dart';
import '../assets/assets_screen.dart';
import '../auth/change_password_screen.dart';
import '../config/config_screen.dart';
import '../crm/crm_screen.dart';
import '../finance/finance_screen.dart';
import '../hrms/hrms_screen.dart';
import '../notifications/notifications_screen.dart';
import '../overview/overview_screen.dart';
import '../procurement/procurement_screen.dart';
import '../projects/projects_screen.dart';
import '../reports/reports_screen.dart';
import '../sales/sales_screen.dart';
import '../settings/settings_screen.dart';

class _NavModuleSpec {
  const _NavModuleSpec({
    required this.id,
    required this.label,
    required this.group,
    required this.subtitle,
    this.shortLabel,
    required this.icon,
    required this.selectedIcon,
    required this.accent,
  });

  final String id;
  final String label;
  final String group;
  final String subtitle;
  final String? shortLabel;
  final IconData icon;
  final IconData selectedIcon;
  final Color accent;

  String get navLabel => shortLabel ?? label;
}

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  String _selectedModuleId = '';
  final TextEditingController _drawerSearchCtrl = TextEditingController();
  String _drawerQuery = '';

  static const List<String> _groupOrder = [
    'COMMAND',
    'PEOPLE & DELIVERY',
    'REVENUE & GROWTH',
    'FINANCE & OPERATIONS',
    'GOVERNANCE & SYSTEM',
  ];

  static const Map<String, _NavModuleSpec> _moduleCatalog = {
    RbacPolicy.modOverview: _NavModuleSpec(
      id: RbacPolicy.modOverview,
      label: 'Executive Overview',
      shortLabel: 'Overview',
      group: 'COMMAND',
      subtitle: 'Cross-module KPIs & pulse',
      icon: Icons.grid_view_outlined,
      selectedIcon: Icons.grid_view_rounded,
      accent: AppTheme.brandIndigo,
    ),
    RbacPolicy.modAi: _NavModuleSpec(
      id: RbacPolicy.modAi,
      label: 'AI Copilot',
      group: 'COMMAND',
      subtitle: 'Assistant, digests & insights',
      icon: Icons.auto_awesome_outlined,
      selectedIcon: Icons.auto_awesome_rounded,
      accent: AppTheme.accentViolet,
    ),
    RbacPolicy.modHr: _NavModuleSpec(
      id: RbacPolicy.modHr,
      label: 'HR',
      group: 'PEOPLE & DELIVERY',
      subtitle: 'Directory, leaves, payroll & ESS',
      icon: Icons.badge_outlined,
      selectedIcon: Icons.badge_rounded,
      accent: AppTheme.accentViolet,
    ),
    RbacPolicy.modProjects: _NavModuleSpec(
      id: RbacPolicy.modProjects,
      label: 'Projects',
      group: 'PEOPLE & DELIVERY',
      subtitle: 'Tasks, standups & time logs',
      icon: Icons.workspaces_outlined,
      selectedIcon: Icons.workspaces_rounded,
      accent: AppTheme.brandCobalt,
    ),
    RbacPolicy.modCrm: _NavModuleSpec(
      id: RbacPolicy.modCrm,
      label: 'CRM',
      group: 'REVENUE & GROWTH',
      subtitle: 'Leads & deal pipeline',
      icon: Icons.leaderboard_outlined,
      selectedIcon: Icons.leaderboard_rounded,
      accent: AppTheme.accentAmber,
    ),
    RbacPolicy.modCustomers: _NavModuleSpec(
      id: RbacPolicy.modCustomers,
      label: 'Customers',
      group: 'REVENUE & GROWTH',
      subtitle: 'Client accounts & summary',
      icon: Icons.groups_outlined,
      selectedIcon: Icons.groups_rounded,
      accent: AppTheme.accentCyan,
    ),
    RbacPolicy.modSales: _NavModuleSpec(
      id: RbacPolicy.modSales,
      label: 'Sales',
      group: 'REVENUE & GROWTH',
      subtitle: 'Quotes, orders & collections',
      icon: Icons.point_of_sale_outlined,
      selectedIcon: Icons.point_of_sale_rounded,
      accent: AppTheme.accentEmerald,
    ),
    RbacPolicy.modFinance: _NavModuleSpec(
      id: RbacPolicy.modFinance,
      label: 'Finance',
      group: 'FINANCE & OPERATIONS',
      subtitle: 'Invoices, bills, expenses & budgets',
      icon: Icons.account_balance_outlined,
      selectedIcon: Icons.account_balance_rounded,
      accent: AppTheme.accentEmerald,
    ),
    RbacPolicy.modProcurement: _NavModuleSpec(
      id: RbacPolicy.modProcurement,
      label: 'Procurement',
      group: 'FINANCE & OPERATIONS',
      subtitle: 'PRs, RFQs, POs & GRNs',
      icon: Icons.shopping_cart_outlined,
      selectedIcon: Icons.shopping_cart_rounded,
      accent: AppTheme.accentAmber,
    ),
    RbacPolicy.modVendors: _NavModuleSpec(
      id: RbacPolicy.modVendors,
      label: 'Vendors',
      group: 'FINANCE & OPERATIONS',
      subtitle: 'Centralized vendor registry',
      icon: Icons.storefront_outlined,
      selectedIcon: Icons.storefront_rounded,
      accent: AppTheme.accentCyan,
    ),
    RbacPolicy.modAssets: _NavModuleSpec(
      id: RbacPolicy.modAssets,
      label: 'Assets',
      group: 'FINANCE & OPERATIONS',
      subtitle: 'Inventory, licenses & maintenance',
      icon: Icons.devices_outlined,
      selectedIcon: Icons.devices_rounded,
      accent: AppTheme.brandIndigo,
    ),
    RbacPolicy.modReports: _NavModuleSpec(
      id: RbacPolicy.modReports,
      label: 'Reports',
      group: 'GOVERNANCE & SYSTEM',
      subtitle: 'Compliance & AI insights',
      icon: Icons.analytics_outlined,
      selectedIcon: Icons.analytics_rounded,
      accent: AppTheme.accentViolet,
    ),
    RbacPolicy.modConfig: _NavModuleSpec(
      id: RbacPolicy.modConfig,
      label: 'Config',
      group: 'GOVERNANCE & SYSTEM',
      subtitle: 'Shifts, leave types & parameters',
      icon: Icons.tune_outlined,
      selectedIcon: Icons.tune_rounded,
      accent: AppTheme.textSecondary,
    ),
    RbacPolicy.modSettings: _NavModuleSpec(
      id: RbacPolicy.modSettings,
      label: 'Settings',
      group: 'GOVERNANCE & SYSTEM',
      subtitle: 'Org profile, users & security',
      icon: Icons.settings_outlined,
      selectedIcon: Icons.settings_rounded,
      accent: AppTheme.textSecondary,
    ),
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final notif = context.read<NotificationProvider>();
      notif.fetchNotifications(silent: true);
      notif.startPolling();
    });
  }

  @override
  void dispose() {
    _drawerSearchCtrl.dispose();
    super.dispose();
  }

  void _selectModule(String moduleId) {
    final auth = context.read<AuthProvider>();
    if (!auth.canAccessModule(moduleId)) return;
    setState(() => _selectedModuleId = moduleId);
  }

  Future<void> _showSwitchUserDialog() async {
    final auth = context.read<AuthProvider>();
    if (!auth.canSwitchUsers) return;
    await auth.fetchSwitchableUsers();
    if (!mounted) return;

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        final users = auth.availableUsers;
        return AlertDialog(
          title: const Text('Switch User (Admin)'),
          content: SizedBox(
            width: 360,
            height: 360,
            child: users.isEmpty
                ? const Center(child: Text('No users available to switch to.'))
                : ListView.separated(
                    itemCount: users.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final u = users[i];
                      final isCurrent = u.id == auth.user?.id;
                      return ListTile(
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: 4),
                        leading: CircleAvatar(
                          backgroundColor:
                              AppTheme.brandIndigo.withValues(alpha: 0.1),
                          child: Text(
                            (u.name.isNotEmpty ? u.name[0] : 'U').toUpperCase(),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppTheme.brandIndigo,
                            ),
                          ),
                        ),
                        title: Text(
                          u.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13.5,
                          ),
                        ),
                        subtitle: Text(
                          '${u.email} • ${u.role}',
                          style: const TextStyle(fontSize: 11.5),
                        ),
                        trailing: isCurrent
                            ? const StatusBadge(label: 'Current')
                            : null,
                        onTap: isCurrent
                            ? null
                            : () async {
                                Navigator.of(ctx).pop();
                                final ok = await auth.switchUser(u.id);
                                if (ok && mounted) {
                                  setState(() => _selectedModuleId = '');
                                  context
                                      .read<NotificationProvider>()
                                      .fetchNotifications(silent: true);
                                }
                              },
                      );
                    },
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildModuleBody(String moduleId, AuthProvider auth) {
    if (!auth.canAccessModule(moduleId)) {
      return const AccessRestrictedView();
    }
    return switch (moduleId) {
      RbacPolicy.modOverview => OverviewScreen(onNavigateModule: _selectModule),
      RbacPolicy.modHr => const HrmsScreen(),
      RbacPolicy.modProjects => const ProjectsScreen(),
      RbacPolicy.modFinance => const FinanceScreen(),
      RbacPolicy.modCrm => const CrmScreen(),
      RbacPolicy.modCustomers => const CrmScreen(customersOnly: true),
      RbacPolicy.modSales => const SalesScreen(),
      RbacPolicy.modProcurement => const ProcurementScreen(),
      RbacPolicy.modVendors => const ProcurementScreen(initialTab: 1),
      RbacPolicy.modAssets => const AssetsScreen(),
      RbacPolicy.modConfig => const ConfigScreen(),
      RbacPolicy.modReports => const ReportsScreen(),
      RbacPolicy.modAi => const AiCopilotScreen(),
      RbacPolicy.modSettings => const SettingsScreen(),
      _ => const AccessRestrictedView(),
    };
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final notifs = context.watch<NotificationProvider>();

    // Strictly render ONLY authorized modules
    final authorizedModules = auth.allowedModules
        .where(_moduleCatalog.containsKey)
        .map((id) => _moduleCatalog[id]!)
        .toList();

    if (authorizedModules.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(auth.orgProfile.name)),
        body: const AccessRestrictedView(
          message: 'No Authorized Modules',
          detail:
              'Your account has no modules assigned. Contact your administrator.',
        ),
      );
    }

    final activeId = authorizedModules.any((m) => m.id == _selectedModuleId)
        ? _selectedModuleId
        : authorizedModules.first.id;
    final activeSpec = authorizedModules.firstWhere((m) => m.id == activeId);

    // Bottom navigation displays up to 4 authorized modules cleanly
    final bottomNavModules = authorizedModules.take(4).toList();
    final bottomSelectedIdx =
        bottomNavModules.indexWhere((m) => m.id == activeId);
    final userInitial =
        (auth.user?.name.isNotEmpty == true ? auth.user!.name[0] : 'U')
            .toUpperCase();

    return Scaffold(
      appBar: AppBar(
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(activeSpec.label),
            Text(
              '${auth.orgProfile.name} • ${auth.canonicalRole}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: AppTheme.textMuted,
              ),
            ),
          ],
        ),
        actions: [
          if (auth.canAccessModule(RbacPolicy.modAi) &&
              activeId != RbacPolicy.modAi)
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: IconButton(
                tooltip: 'AI Copilot',
                style: IconButton.styleFrom(
                  backgroundColor:
                      AppTheme.accentViolet.withValues(alpha: 0.1),
                  foregroundColor: AppTheme.accentViolet,
                ),
                icon: const Icon(Icons.auto_awesome_rounded, size: 19),
                onPressed: () => _selectModule(RbacPolicy.modAi),
              ),
            ),
          IconButton(
            tooltip: 'Notifications',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const NotificationsScreen(),
                ),
              );
            },
            icon: Badge(
              isLabelVisible: notifs.unreadCount > 0,
              backgroundColor: AppTheme.accentRose,
              label: Text(
                notifs.unreadCount > 99 ? '99+' : '${notifs.unreadCount}',
              ),
              child: const Icon(Icons.notifications_none_rounded),
            ),
          ),
          PopupMenuButton<String>(
            offset: const Offset(0, 48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            icon: CircleAvatar(
              radius: 16,
              backgroundColor: AppTheme.brandIndigo.withValues(alpha: 0.12),
              child: Text(
                userInitial,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.brandIndigo,
                ),
              ),
            ),
            onSelected: (value) async {
              if (value == 'switch_user') {
                await _showSwitchUserDialog();
              } else if (value == 'change_password') {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const ChangePasswordScreen(),
                  ),
                );
              } else if (value == 'logout') {
                await auth.logout();
              }
            },
            itemBuilder: (_) => [
              if (auth.canSwitchUsers)
                const PopupMenuItem(
                  value: 'switch_user',
                  child: ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.switch_account_outlined),
                    title: Text('Switch User'),
                  ),
                ),
              const PopupMenuItem(
                value: 'change_password',
                child: ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.password_outlined),
                  title: Text('Change Password'),
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem(
                value: 'logout',
                child: ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.logout_rounded, color: AppTheme.accentRose),
                  title: Text(
                    'Sign Out',
                    style: TextStyle(color: AppTheme.accentRose),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 6),
        ],
      ),
      drawer: _buildSideMenuDrawer(
        context: context,
        auth: auth,
        notifs: notifs,
        authorizedModules: authorizedModules,
        activeId: activeId,
        userInitial: userInitial,
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 260),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) {
          final slide = Tween<Offset>(
            begin: const Offset(0, 0.02),
            end: Offset.zero,
          ).animate(animation);
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(position: slide, child: child),
          );
        },
        child: KeyedSubtree(
          key: ValueKey(activeId),
          child: _buildModuleBody(activeId, auth),
        ),
      ),
      bottomNavigationBar: bottomNavModules.length >= 2
          ? Container(
              decoration: BoxDecoration(
                color: Colors.white,
                border: const Border(
                  top: BorderSide(color: AppTheme.cardBorder),
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.brandNavy.withValues(alpha: 0.04),
                    blurRadius: 12,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: NavigationBar(
                selectedIndex: bottomSelectedIdx >= 0 ? bottomSelectedIdx : 0,
                onDestinationSelected: (idx) =>
                    _selectModule(bottomNavModules[idx].id),
                destinations: bottomNavModules
                    .map(
                      (m) => NavigationDestination(
                        icon: Icon(m.icon),
                        selectedIcon: Icon(m.selectedIcon),
                        label: m.navLabel,
                      ),
                    )
                    .toList(),
              ),
            )
          : null,
    );
  }

  Widget _buildSideMenuDrawer({
    required BuildContext context,
    required AuthProvider auth,
    required NotificationProvider notifs,
    required List<_NavModuleSpec> authorizedModules,
    required String activeId,
    required String userInitial,
  }) {
    final q = _drawerQuery.trim().toLowerCase();
    // Filter ONLY within authorizedModules — unauthorized modules are never indexed or shown.
    final visibleModules = q.isEmpty
        ? authorizedModules
        : authorizedModules
            .where((m) =>
                m.label.toLowerCase().contains(q) ||
                m.subtitle.toLowerCase().contains(q) ||
                m.group.toLowerCase().contains(q))
            .toList();

    final grouped = <String, List<_NavModuleSpec>>{};
    for (final group in _groupOrder) {
      final items = visibleModules.where((m) => m.group == group).toList();
      if (items.isNotEmpty) {
        grouped[group] = items;
      }
    }

    return Drawer(
      width: 308,
      backgroundColor: AppTheme.surfaceBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(26)),
      ),
      child: Column(
        children: [
          // --- Executive Header ---
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(
              18,
              MediaQuery.of(context).padding.top + 18,
              18,
              18,
            ),
            decoration: const BoxDecoration(gradient: AppTheme.heroGradient),
            child: Stack(
              children: [
                Positioned(
                  right: -24,
                  top: -24,
                  child: Container(
                    width: 110,
                    height: 110,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.06),
                    ),
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(7),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.hub_rounded,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            auth.orgProfile.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            auth.orgProfile.currency,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.45),
                              width: 1.5,
                            ),
                          ),
                          child: CircleAvatar(
                            radius: 21,
                            backgroundColor:
                                Colors.white.withValues(alpha: 0.16),
                            child: Text(
                              userInitial,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                auth.user?.name ?? '',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14.5,
                                ),
                              ),
                              Text(
                                auth.user?.email ?? '',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.76),
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.22),
                        ),
                      ),
                      child: Text(
                        auth.canonicalRole,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // --- Quick Module Search (authorized modules only) ---
          if (authorizedModules.length > 4)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
              child: TextField(
                controller: _drawerSearchCtrl,
                onChanged: (v) => setState(() => _drawerQuery = v),
                style: const TextStyle(fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'Jump to workspace...',
                  isDense: true,
                  prefixIcon: const Icon(Icons.search_rounded, size: 18),
                  suffixIcon: _drawerQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close_rounded, size: 16),
                          onPressed: () {
                            _drawerSearchCtrl.clear();
                            setState(() => _drawerQuery = '');
                          },
                        )
                      : null,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                ),
              ),
            ),

          // --- Grouped Authorized Modules ---
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              children: [
                if (grouped.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'No matching authorized workspaces.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppTheme.textMuted, fontSize: 12.5),
                    ),
                  )
                else
                  ...grouped.entries.expand((entry) {
                    return [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(10, 12, 10, 6),
                        child: Text(
                          entry.key,
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                            color: AppTheme.textMuted,
                          ),
                        ),
                      ),
                      ...entry.value.map(
                        (mod) => _drawerModuleTile(
                          mod: mod,
                          selected: mod.id == activeId,
                          onTap: () {
                            Navigator.of(context).pop();
                            _drawerSearchCtrl.clear();
                            setState(() => _drawerQuery = '');
                            _selectModule(mod.id);
                          },
                        ),
                      ),
                    ];
                  }),
                const Padding(
                  padding: EdgeInsets.fromLTRB(10, 12, 10, 6),
                  child: Text(
                    'INBOX',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      color: AppTheme.textMuted,
                    ),
                  ),
                ),
                Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () {
                      Navigator.of(context).pop();
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const NotificationsScreen(),
                        ),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 11,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppTheme.cardBorder),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppTheme.accentRose.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.notifications_none_rounded,
                              size: 18,
                              color: AppTheme.accentRose,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Notifications',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  'Role-scoped alerts',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppTheme.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (notifs.unreadCount > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.accentRose,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '${notifs.unreadCount}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // --- Modern Footer Actions ---
          Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: AppTheme.cardBorder)),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                child: Row(
                  children: [
                    if (auth.canSwitchUsers)
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                          ),
                          onPressed: () async {
                            Navigator.of(context).pop();
                            await _showSwitchUserDialog();
                          },
                          icon: const Icon(
                            Icons.switch_account_outlined,
                            size: 16,
                          ),
                          label: const Text(
                            'Switch',
                            style: TextStyle(fontSize: 12),
                          ),
                        ),
                      ),
                    if (auth.canSwitchUsers) const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.accentRose,
                          side: BorderSide(
                            color: AppTheme.accentRose.withValues(alpha: 0.35),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                        onPressed: () async {
                          Navigator.of(context).pop();
                          await auth.logout();
                        },
                        icon: const Icon(Icons.logout_rounded, size: 16),
                        label: const Text(
                          'Sign Out',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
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

  Widget _drawerModuleTile({
    required _NavModuleSpec mod,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: selected ? Colors.white : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected
                    ? mod.accent.withValues(alpha: 0.35)
                    : Colors.transparent,
              ),
              boxShadow: selected ? AppTheme.softShadow : null,
            ),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 3.5,
                  height: selected ? 24 : 0,
                  margin: const EdgeInsets.only(right: 8),
                  decoration: BoxDecoration(
                    color: mod.accent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: selected
                        ? mod.accent.withValues(alpha: 0.14)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: selected
                          ? mod.accent.withValues(alpha: 0.2)
                          : AppTheme.cardBorder,
                    ),
                  ),
                  child: Icon(
                    selected ? mod.selectedIcon : mod.icon,
                    size: 18,
                    color: selected ? mod.accent : AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        mod.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w600,
                          color: selected
                              ? mod.accent
                              : AppTheme.textPrimary,
                        ),
                      ),
                      Text(
                        mod.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppTheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
