import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/config_provider.dart';
import '../../widgets/common_widgets.dart';

class ConfigScreen extends StatefulWidget {
  const ConfigScreen({super.key});

  @override
  State<ConfigScreen> createState() => _ConfigScreenState();
}

class _ConfigScreenState extends State<ConfigScreen> {
  int _tabIndex = 0;
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';

  static const _tabs = [
    'Work Shifts',
    'Leave Types',
    'System Params',
    'Dropdowns',
    'RBAC Roles',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ConfigProvider>().fetchConfigs();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _showAddShiftDialog() async {
    final nameCtrl = TextEditingController();
    final startCtrl = TextEditingController(text: '09:00');
    final endCtrl = TextEditingController(text: '18:00');

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Work Shift'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Shift Name *'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: startCtrl,
              decoration: const InputDecoration(labelText: 'Start Time'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: endCtrl,
              decoration: const InputDecoration(labelText: 'End Time'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty) return;
              final ok = await context.read<ConfigProvider>().createWorkShift({
                'name': nameCtrl.text.trim(),
                'startTime': startCtrl.text.trim(),
                'endTime': endCtrl.text.trim(),
              });
              if (ok && ctx.mounted) Navigator.of(ctx).pop();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _showAddLeaveTypeDialog() async {
    final nameCtrl = TextEditingController();
    final codeCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Leave Type'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Leave Type Name *'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: codeCtrl,
              decoration: const InputDecoration(labelText: 'Code'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty) return;
              final ok = await context.read<ConfigProvider>().createLeaveType({
                'name': nameCtrl.text.trim(),
                if (codeCtrl.text.trim().isNotEmpty)
                  'code': codeCtrl.text.trim(),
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
    final cfg = context.watch<ConfigProvider>();

    if (cfg.isForbidden) {
      return AccessRestrictedView(
        message: cfg.errorMessage ?? 'Access Restricted',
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
                onRefresh: cfg.fetchConfigs,
                child: switch (_tabIndex) {
                  0 => _buildConfigList(
                      cfg.workShifts,
                      title: 'Work Shifts (${cfg.workShifts.length})',
                      icon: Icons.schedule_rounded,
                      emptyTitle: 'No work shifts configured',
                      onAdd: _showAddShiftDialog,
                    ),
                  1 => _buildConfigList(
                      cfg.leaveTypes,
                      title: 'Leave Types (${cfg.leaveTypes.length})',
                      icon: Icons.event_note_rounded,
                      emptyTitle: 'No leave types configured',
                      onAdd: _showAddLeaveTypeDialog,
                    ),
                  2 => _buildConfigList(
                      cfg.systemParameters,
                      title:
                          'System Parameters (${cfg.systemParameters.length})',
                      icon: Icons.tune_rounded,
                      emptyTitle: 'No system parameters configured',
                    ),
                  3 => _buildConfigList(
                      cfg.dropdownGroups,
                      title: 'Dropdown Groups (${cfg.dropdownGroups.length})',
                      icon: Icons.list_alt_rounded,
                      emptyTitle: 'No dropdown groups configured',
                    ),
                  4 => _buildConfigList(
                      cfg.roles,
                      title: 'RBAC Roles (${cfg.roles.length})',
                      icon: Icons.admin_panel_settings_rounded,
                      emptyTitle: 'No RBAC roles returned',
                    ),
                  _ => const SizedBox.shrink(),
                },
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildConfigList(
    List<Map<String, dynamic>> rawItems, {
    required String title,
    required IconData icon,
    required String emptyTitle,
    VoidCallback? onAdd,
  }) {
    final q = _searchQuery.trim().toLowerCase();
    final items = q.isEmpty
        ? rawItems
        : rawItems
            .where((r) =>
                r.values.any((v) => v.toString().toLowerCase().contains(q)))
            .toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionHeader(
          title: title,
          subtitle: 'Master configuration records',
          trailing: onAdd != null
              ? FilledButton.icon(
                  onPressed: onAdd,
                  icon: const Icon(Icons.add_rounded, size: 17),
                  label: const Text('Add'),
                )
              : null,
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _searchCtrl,
          onChanged: (v) => setState(() => _searchQuery = v),
          decoration: InputDecoration(
            hintText: 'Search configurations...',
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
}
