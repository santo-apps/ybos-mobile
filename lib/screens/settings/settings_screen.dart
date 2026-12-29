import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/config_provider.dart';
import '../../widgets/common_widgets.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  int _tabIndex = 0;
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';

  static const _tabs = [
    'Organization',
    'Users',
    'Audit Logs',
    'Security & DB',
    'Sessions',
  ];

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
    final auth = context.read<AuthProvider>();
    await auth.fetchSessions();
    if (auth.isAdmin && mounted) {
      await context.read<ConfigProvider>().fetchAdminSettings();
    }
  }

  Future<void> _showEditOrgDialog(AuthProvider auth) async {
    final org = auth.orgProfile;
    final nameCtrl = TextEditingController(text: org.name);
    final emailCtrl = TextEditingController(text: org.email);
    final websiteCtrl = TextEditingController(text: org.website);
    final addressCtrl = TextEditingController(text: org.address);

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Organization Profile'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration:
                    const InputDecoration(labelText: 'Organization Name *'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: emailCtrl,
                decoration: const InputDecoration(labelText: 'Contact Email'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: websiteCtrl,
                decoration: const InputDecoration(labelText: 'Website'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: addressCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'HQ Address'),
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
              final ok = await auth.updateOrgProfile({
                'companyName': nameCtrl.text.trim(),
                'name': nameCtrl.text.trim(),
                'contactEmail': emailCtrl.text.trim(),
                'website': websiteCtrl.text.trim(),
                'hqAddress': addressCtrl.text.trim(),
              });
              if (ok && ctx.mounted) Navigator.of(ctx).pop();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final cfg = context.watch<ConfigProvider>();

    if (!auth.isAdmin) {
      return const AccessRestrictedView(
        message: 'Access Restricted',
        detail: 'System Settings are restricted to Owner and Admin roles.',
      );
    }

    return Column(
      children: [
        PremiumTabBar(
          labels: _tabs,
          selectedIndex: _tabIndex,
          onSelected: (i) {
            _searchCtrl.clear();
            setState(() {
              _tabIndex = i;
              _searchQuery = '';
            });
          },
        ),
        const Divider(height: 1),
        if (cfg.errorMessage != null)
          ErrorBanner(
            message: cfg.errorMessage!,
            isForbidden: cfg.isForbidden,
            onDismiss: cfg.clearError,
          ),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            switchInCurve: Curves.easeOutCubic,
            child: KeyedSubtree(
              key: ValueKey(_tabIndex),
              child: RefreshIndicator(
                onRefresh: _load,
                child: switch (_tabIndex) {
                  0 => _buildOrgTab(auth),
                  1 => _buildUsersTab(cfg),
                  2 => _buildAuditLogsTab(cfg),
                  3 => _buildSecurityTab(cfg),
                  4 => _buildSessionsTab(auth),
                  _ => const SizedBox.shrink(),
                },
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOrgTab(AuthProvider auth) {
    final org = auth.orgProfile;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        FadeSlideIn(
          child: GradientHeroBanner(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.business_rounded,
                    color: Colors.white,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        org.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 17,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        org.tagline,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.78),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                FilledButton.tonal(
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppTheme.brandNavy,
                  ),
                  onPressed: () => _showEditOrgDialog(auth),
                  child: const Text('Edit'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        PremiumSurfaceCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              _specRow('Legal Name', org.legalName),
              _specRow('Currency', '${org.currency} (${org.currencySymbol})'),
              _specRow('Locale', org.locale),
              _specRow('Timezone', org.timezone),
              _specRow('Contact Email', org.email),
              _specRow('Contact Phone', org.phone),
              _specRow('Website', org.website),
              _specRow('HQ Address', org.address),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildUsersTab(ConfigProvider cfg) {
    final q = _searchQuery.trim().toLowerCase();
    final filtered = cfg.users.where((u) {
      if (q.isEmpty) return true;
      return '${u.name} ${u.email} ${u.role} ${u.department}'
          .toLowerCase()
          .contains(q);
    }).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionHeader(
          title: 'User Accounts (${cfg.users.length})',
          subtitle: 'Manage platform access & roles',
          trailing: FilledButton.tonalIcon(
            onPressed: cfg.syncEmployeesToUsers,
            icon: const Icon(Icons.sync_rounded, size: 17),
            label: const Text('Sync'),
          ),
        ),
        const SizedBox(height: 12),
        _buildSearchBox('Search users by name, email, or role...'),
        const SizedBox(height: 12),
        if (filtered.isEmpty)
          const EmptyStateView(
            icon: Icons.manage_accounts_outlined,
            title: 'No user accounts found',
          )
        else
          ...filtered.map(
            (u) => PremiumSurfaceCard(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  CircleAvatar(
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
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          u.name,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          '${u.email} • ${u.role}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  StatusBadge(label: u.status),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildAuditLogsTab(ConfigProvider cfg) {
    final q = _searchQuery.trim().toLowerCase();
    final filtered = q.isEmpty
        ? cfg.auditLogs
        : cfg.auditLogs
            .where((a) =>
                a.values.any((v) => v.toString().toLowerCase().contains(q)))
            .toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionHeader(
          title: 'Security Audit Logs (${cfg.auditLogs.length})',
          subtitle: 'Recent administrative & authentication events',
        ),
        const SizedBox(height: 12),
        _buildSearchBox('Search audit actions, users, or IPs...'),
        const SizedBox(height: 12),
        if (filtered.isEmpty)
          const EmptyStateView(
            icon: Icons.history_outlined,
            title: 'No audit logs found',
          )
        else
          ...filtered.map(
            (e) => GenericRecordCard(record: e, icon: Icons.history_rounded),
          ),
      ],
    );
  }

  Widget _buildSecurityTab(ConfigProvider cfg) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionHeader(
          title: 'Security & Database Health',
          subtitle: 'Vulnerability scan & runtime DB metrics',
          trailing: FilledButton.icon(
            onPressed: cfg.runSecurityScan,
            icon: const Icon(Icons.security_rounded, size: 17),
            label: const Text('Run Scan'),
          ),
        ),
        const SizedBox(height: 12),
        if (cfg.databaseStatus.isNotEmpty)
          PremiumSurfaceCard(
            padding: const EdgeInsets.all(14),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: cfg.databaseStatus.entries
                  .where((e) =>
                      e.value is String || e.value is num || e.value is bool)
                  .map((e) => Chip(label: Text('${e.key}: ${e.value}')))
                  .toList(),
            ),
          ),
        const SizedBox(height: 12),
        if (cfg.vulnerabilities.isEmpty)
          const PremiumSurfaceCard(
            child: Text(
              'No security findings reported.',
              style: TextStyle(color: AppTheme.textMuted),
            ),
          )
        else
          ...cfg.vulnerabilities.map(
            (v) => GenericRecordCard(
              record: v,
              icon: Icons.shield_outlined,
            ),
          ),
      ],
    );
  }

  Widget _buildSessionsTab(AuthProvider auth) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionHeader(
          title: 'Active Sessions (${auth.sessions.length})',
          subtitle: 'Manage signed-in devices & tokens',
          trailing: OutlinedButton(
            onPressed: auth.revokeAllSessions,
            child: const Text('Revoke All'),
          ),
        ),
        const SizedBox(height: 12),
        if (auth.sessions.isEmpty)
          const EmptyStateView(
            icon: Icons.devices_other_outlined,
            title: 'No active sessions listed',
          )
        else
          ...auth.sessions.map(
            (s) => PremiumSurfaceCard(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.userAgent ?? 'Session ${s.id}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          [
                            if (s.ipAddress != null) s.ipAddress!,
                            if (s.expiresAt != null) 'Expires: ${s.expiresAt}',
                          ].join(' • '),
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  s.isCurrent
                      ? const StatusBadge(label: 'Current')
                      : IconButton(
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            color: AppTheme.accentRose,
                          ),
                          onPressed: () => auth.revokeSession(s.id),
                        ),
                ],
              ),
            ),
          ),
      ],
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
            width: 118,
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
