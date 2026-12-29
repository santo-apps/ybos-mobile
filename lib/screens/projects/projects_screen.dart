import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/projects_provider.dart';
import '../../widgets/common_widgets.dart';
import 'task_detail_sheet.dart';

class ProjectsScreen extends StatefulWidget {
  const ProjectsScreen({super.key});

  @override
  State<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends State<ProjectsScreen> {
  int _tabIndex = 0;
  bool _showSummary = true;
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';

  // Projects filter/sort
  String? _projectStatusFilter;
  ProjectSortField _projectSort = ProjectSortField.nameAsc;

  // Tasks filter/sort
  String? _taskStatusFilter;
  String? _taskPriorityFilter;
  TaskSortField _taskSort = TaskSortField.dueDateSoonest;

  // Standups filter
  bool _blockersOnly = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadInitial());
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadInitial() async {
    if (!mounted) return;
    final p = context.read<ProjectsProvider>();
    await Future.wait([
      p.fetchProjects(),
      p.fetchTasks(),
      p.fetchStandups(),
      p.fetchTimeLogs(),
    ]);
  }

  void _switchTab(int idx, List<String> tabs, ProjectsProvider projects) {
    _searchCtrl.clear();
    setState(() {
      _tabIndex = idx;
      _searchQuery = '';
    });
    if (tabs[idx] == 'Planning') {
      projects.fetchPlanningEntities();
    } else if (tabs[idx] == 'Governance') {
      projects.fetchGovernanceEntities();
    }
  }

  String _projectSortLabel(ProjectSortField f) {
    return switch (f) {
      ProjectSortField.nameAsc => 'Name (A → Z)',
      ProjectSortField.progressHighToLow => 'Progress (High → Low)',
      ProjectSortField.progressLowToHigh => 'Progress (Low → High)',
      ProjectSortField.endDateSoonest => 'End Date (Soonest)',
      ProjectSortField.statusAsc => 'Status (A → Z)',
    };
  }

  String _taskSortLabel(TaskSortField f) {
    return switch (f) {
      TaskSortField.dueDateSoonest => 'Due Date (Soonest)',
      TaskSortField.priorityHighToLow => 'Priority (High → Low)',
      TaskSortField.progressHighToLow => 'Progress (High → Low)',
      TaskSortField.titleAsc => 'Title (A → Z)',
      TaskSortField.statusAsc => 'Status (A → Z)',
    };
  }

  Future<void> _showCreateTaskDialog() async {
    final p = context.read<ProjectsProvider>();
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final assigneeCtrl = TextEditingController();
    String selectedProjectId =
        p.projects.isNotEmpty ? p.projects.first.id : '';
    String priority = 'medium';

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) => AlertDialog(
          title: const Text('Create Task'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (p.projects.isNotEmpty)
                  DropdownButtonFormField<String>(
                    initialValue: selectedProjectId,
                    decoration: const InputDecoration(labelText: 'Project'),
                    items: p.projects
                        .map((pr) => DropdownMenuItem(
                              value: pr.id,
                              child: Text(pr.name),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        setStateDialog(() => selectedProjectId = v);
                      }
                    },
                  ),
                const SizedBox(height: 10),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Task Title *'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: descCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Description'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: assigneeCtrl,
                  decoration: const InputDecoration(labelText: 'Assignee Name'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: priority,
                  decoration: const InputDecoration(labelText: 'Priority'),
                  items: const ['low', 'medium', 'high', 'critical']
                      .map((pr) => DropdownMenuItem(
                            value: pr,
                            child: Text(pr.toUpperCase()),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setStateDialog(() => priority = v);
                  },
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
                if (titleCtrl.text.trim().isEmpty) return;
                final ok = await p.createTask({
                  'title': titleCtrl.text.trim(),
                  'description': descCtrl.text.trim(),
                  if (selectedProjectId.isNotEmpty)
                    'projectId': selectedProjectId,
                  if (assigneeCtrl.text.trim().isNotEmpty)
                    'assigneeName': assigneeCtrl.text.trim(),
                  'priority': priority,
                  'status': 'todo',
                });
                if (ok && ctx.mounted) Navigator.of(ctx).pop();
              },
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showStandupDialog() async {
    final p = context.read<ProjectsProvider>();
    final yesterdayCtrl = TextEditingController();
    final todayCtrl = TextEditingController();
    final blockersCtrl = TextEditingController();
    String severity = 'none';
    String? projectId = p.projects.isNotEmpty ? p.projects.first.id : null;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) => AlertDialog(
          title: const Text('Submit Daily Standup'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (p.projects.isNotEmpty)
                  DropdownButtonFormField<String>(
                    initialValue: projectId,
                    decoration: const InputDecoration(labelText: 'Project'),
                    items: p.projects
                        .map((pr) => DropdownMenuItem(
                              value: pr.id,
                              child: Text(pr.name),
                            ))
                        .toList(),
                    onChanged: (v) => setStateDialog(() => projectId = v),
                  ),
                const SizedBox(height: 10),
                TextField(
                  controller: yesterdayCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Completed Yesterday *',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: todayCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Planned Today *',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: blockersCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Blockers'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: severity,
                  decoration:
                      const InputDecoration(labelText: 'Blocker Severity'),
                  items: const ['none', 'low', 'medium', 'high', 'critical']
                      .map((s) => DropdownMenuItem(
                            value: s,
                            child: Text(s.toUpperCase()),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setStateDialog(() => severity = v);
                  },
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
                if (yesterdayCtrl.text.trim().isEmpty ||
                    todayCtrl.text.trim().isEmpty) {
                  return;
                }
                final ok = await p.submitStandup(
                  projectId: projectId,
                  yesterday: yesterdayCtrl.text.trim(),
                  today: todayCtrl.text.trim(),
                  blockers: blockersCtrl.text.trim(),
                  blockerSeverity: severity,
                );
                if (ok && ctx.mounted) Navigator.of(ctx).pop();
              },
              child: const Text('Submit'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showTimeLogDialog() async {
    final p = context.read<ProjectsProvider>();
    final dateCtrl = TextEditingController(
      text: DateFormat('yyyy-MM-dd').format(DateTime.now()),
    );
    final hoursCtrl = TextEditingController(text: '1');
    final descCtrl = TextEditingController();
    String projectId = p.projects.isNotEmpty ? p.projects.first.id : '';

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) => AlertDialog(
          title: const Text('Log Time'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (p.projects.isNotEmpty)
                  DropdownButtonFormField<String>(
                    initialValue: projectId,
                    decoration: const InputDecoration(labelText: 'Project *'),
                    items: p.projects
                        .map((pr) => DropdownMenuItem(
                              value: pr.id,
                              child: Text(pr.name),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setStateDialog(() => projectId = v);
                    },
                  ),
                const SizedBox(height: 10),
                TextField(
                  controller: dateCtrl,
                  decoration: const InputDecoration(labelText: 'Date'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: hoursCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Hours *'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: descCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Work Summary *'),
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
                final hours = double.tryParse(hoursCtrl.text.trim()) ?? 0;
                if (projectId.isEmpty ||
                    hours <= 0 ||
                    descCtrl.text.trim().isEmpty) {
                  return;
                }
                final ok = await p.submitTimeLog(
                  projectId: projectId,
                  date: dateCtrl.text.trim(),
                  hours: hours,
                  description: descCtrl.text.trim(),
                );
                if (ok && ctx.mounted) Navigator.of(ctx).pop();
              },
              child: const Text('Save Log'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final projects = context.watch<ProjectsProvider>();
    final showFinancials = auth.canViewProjectFinancials;
    final symbol = auth.orgProfile.currencySymbol;

    final tabs = [
      'Projects',
      'Tasks',
      'Standups',
      'Time Logs',
      if (!auth.isRegularEmployee) 'Planning',
      if (!auth.isRegularEmployee) 'Governance',
    ];
    final safeIndex = _tabIndex.clamp(0, tabs.length - 1);

    return Column(
      children: [
        PremiumTabBar(
          labels: tabs,
          selectedIndex: safeIndex,
          onSelected: (i) => _switchTab(i, tabs, projects),
        ),
        const Divider(height: 1),
        if (projects.errorMessage != null)
          ErrorBanner(
            message: projects.errorMessage!,
            isForbidden: projects.isForbidden,
            onDismiss: projects.clearError,
          ),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            switchInCurve: Curves.easeOutCubic,
            child: KeyedSubtree(
              key: ValueKey(tabs[safeIndex]),
              child: switch (tabs[safeIndex]) {
                'Projects' =>
                  _buildProjectsList(projects, showFinancials, symbol, tabs),
                'Tasks' => _buildTasksList(auth, projects),
                'Standups' => _buildStandupsList(auth, projects),
                'Time Logs' => _buildTimeLogsList(projects),
                'Planning' => _buildPlanningTab(projects),
                'Governance' => _buildGovernanceTab(projects),
                _ => const SizedBox.shrink(),
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProjectsList(
    ProjectsProvider provider,
    bool showFinancials,
    String symbol,
    List<String> tabs,
  ) {
    if (provider.isLoading && provider.projects.isEmpty) {
      return const ShimmerListPlaceholder();
    }
    final filtered = provider.filterAndSortProjects(
      query: _searchQuery,
      statusFilter: _projectStatusFilter,
      sortBy: _projectSort,
    );
    final avgPct = provider.averageProjectProgress.round();

    return RefreshIndicator(
      onRefresh: _loadInitial,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SectionHeader(
            title: 'Projects Summary',
            subtitle: showFinancials
                ? 'Portfolio delivery, tasks & budget tracking'
                : 'Mapped projects & delivery progress',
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
            duration: const Duration(milliseconds: 220),
            crossFadeState: _showSummary
                ? CrossFadeState.showFirst
                : CrossFadeState.showSecond,
            secondChild: const SizedBox(height: 8),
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
                                    'Active Projects',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color:
                                          Colors.white.withValues(alpha: 0.78),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${provider.activeProjectsCount} of ${provider.projects.length}',
                                    style: const TextStyle(
                                      fontSize: 25,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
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
                                '$avgPct% Avg Progress',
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
                            value: (provider.averageProjectProgress / 100)
                                .clamp(0.0, 1.0),
                            backgroundColor:
                                Colors.white.withValues(alpha: 0.18),
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              Color(0xFF38BDF8),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: _heroMetric(
                                'Tasks Done',
                                '${provider.completedTasksCount}/${provider.tasks.length}',
                              ),
                            ),
                            Expanded(
                              child: _heroMetric(
                                'Logged Hours',
                                '${provider.totalLoggedHours.toStringAsFixed(1)}h',
                              ),
                            ),
                            // Financials strictly HIDDEN for Regular Employee
                            if (showFinancials)
                              Expanded(
                                child: _heroMetric(
                                  'Total Budget',
                                  CurrencyFormatter.format(
                                    provider.totalProjectsBudget,
                                    symbol: symbol,
                                  ),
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
                    mainAxisExtent: 112,
                  ),
                  children: [
                    MetricCard(
                      label: 'In Progress Tasks',
                      value: '${provider.inProgressTasksCount}',
                      icon: Icons.pending_actions_rounded,
                      accentColor: AppTheme.brandCobalt,
                      subtitle: '${provider.blockedTasksCount} blocked',
                      onTap: () => _switchTab(1, tabs, provider),
                    ),
                    MetricCard(
                      label: 'Standups',
                      value: '${provider.standups.length}',
                      icon: Icons.forum_rounded,
                      accentColor: AppTheme.accentViolet,
                      subtitle: '${provider.blockerStandupsCount} blockers',
                      onTap: () => _switchTab(2, tabs, provider),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),

          // Search + Filter + Sort
          Row(
            children: [
              Expanded(
                child: _buildSearchBox('Search project name, lead, status...'),
              ),
              const SizedBox(width: 8),
              Badge(
                isLabelVisible: _projectStatusFilter != null,
                label: const Text('1'),
                backgroundColor: AppTheme.brandIndigo,
                child: IconButton.outlined(
                  tooltip: 'Filter projects',
                  style:
                      _toolbarBtnStyle(active: _projectStatusFilter != null),
                  icon: Icon(
                    Icons.tune_rounded,
                    size: 20,
                    color: _projectStatusFilter != null
                        ? AppTheme.brandIndigo
                        : AppTheme.textPrimary,
                  ),
                  onPressed: () => _openSingleStatusFilter(
                    title: 'Filter Projects by Status',
                    statuses: provider.uniqueProjectStatuses,
                    current: _projectStatusFilter,
                    onApply: (v) => setState(() => _projectStatusFilter = v),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.outlined(
                tooltip: 'Sort projects',
                style: _toolbarBtnStyle(),
                icon: const Icon(Icons.sort_rounded, size: 20),
                onPressed: () => _openSortSheet<ProjectSortField>(
                  title: 'Sort Projects By',
                  values: ProjectSortField.values,
                  selected: _projectSort,
                  labelOf: _projectSortLabel,
                  onSelected: (v) => setState(() => _projectSort = v),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _resultCountRow(
            filtered.length,
            provider.projects.length,
            'projects',
            _projectSortLabel(_projectSort),
          ),
          const SizedBox(height: 12),
          if (filtered.isEmpty)
            const EmptyStateView(
              icon: Icons.folder_off_outlined,
              title: 'No mapped projects found',
              subtitle:
                  'Projects assigned or visible to your role will appear here.',
            )
          else
            ...filtered.map(
              (pr) => FadeSlideIn(
                child: PremiumSurfaceCard(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              pr.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15.5,
                              ),
                            ),
                          ),
                          if (pr.status.isNotEmpty)
                            StatusBadge(label: pr.status),
                        ],
                      ),
                      if (pr.description.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          pr.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 12,
                        runSpacing: 4,
                        children: [
                          if (pr.managerName.isNotEmpty)
                            Text(
                              'Lead: ${pr.managerName}',
                              style: const TextStyle(fontSize: 12),
                            ),
                          if (pr.startDate.isNotEmpty || pr.endDate.isNotEmpty)
                            Text(
                              '${pr.startDate} → ${pr.endDate}',
                              style: const TextStyle(fontSize: 12),
                            ),
                          Text(
                            'Progress: ${pr.progress.round()}%',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          minHeight: 7,
                          value: (pr.progress / 100).clamp(0.0, 1.0),
                        ),
                      ),
                      // Financials strictly HIDDEN for Regular Employee
                      if (showFinancials &&
                          (pr.budget != null ||
                              pr.spent != null ||
                              pr.margin != null)) ...[
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 12,
                          runSpacing: 4,
                          children: [
                            if (pr.budget != null)
                              Text(
                                'Budget: ${CurrencyFormatter.format(pr.budget!, symbol: symbol)}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.brandIndigo,
                                ),
                              ),
                            if (pr.spent != null)
                              Text(
                                'Spent: ${CurrencyFormatter.format(pr.spent!, symbol: symbol)}',
                                style: const TextStyle(fontSize: 12),
                              ),
                            if (pr.margin != null)
                              Text(
                                'Margin: ${pr.margin!.toStringAsFixed(1)}%',
                                style: const TextStyle(fontSize: 12),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTasksList(AuthProvider auth, ProjectsProvider provider) {
    if (provider.isLoading && provider.tasks.isEmpty) {
      return const ShimmerListPlaceholder();
    }
    final filtered = provider.filterAndSortTasks(
      query: _searchQuery,
      statusFilter: _taskStatusFilter,
      priorityFilter: _taskPriorityFilter,
      sortBy: _taskSort,
    );
    final activeFilters = (_taskStatusFilter != null ? 1 : 0) +
        (_taskPriorityFilter != null ? 1 : 0);

    return RefreshIndicator(
      onRefresh: provider.fetchTasks,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SectionHeader(
            title: 'Tasks (${provider.tasks.length})',
            subtitle: auth.isRegularEmployee
                ? 'Tap an assigned task to update status, progress & hours'
                : 'Track deliverables, priorities & comments',
            trailing: auth.canManageProjects
                ? FilledButton.icon(
                    onPressed: _showCreateTaskDialog,
                    icon: const Icon(Icons.add_rounded, size: 17),
                    label: const Text('New Task'),
                  )
                : null,
          ),
          const SizedBox(height: 12),
          GridView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              mainAxisExtent: 98,
            ),
            children: [
              MetricCard(
                label: 'In Progress',
                value: '${provider.inProgressTasksCount}',
                icon: Icons.play_circle_outline_rounded,
                accentColor: AppTheme.brandCobalt,
              ),
              MetricCard(
                label: 'Blocked',
                value: '${provider.blockedTasksCount}',
                icon: Icons.block_rounded,
                accentColor: AppTheme.accentRose,
              ),
              MetricCard(
                label: 'Done',
                value: '${provider.completedTasksCount}',
                icon: Icons.check_circle_rounded,
                accentColor: AppTheme.accentEmerald,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _buildSearchBox('Search tasks, assignee, priority...'),
              ),
              const SizedBox(width: 8),
              Badge(
                isLabelVisible: activeFilters > 0,
                label: Text('$activeFilters'),
                backgroundColor: AppTheme.brandIndigo,
                child: IconButton.outlined(
                  tooltip: 'Filter tasks',
                  style: _toolbarBtnStyle(active: activeFilters > 0),
                  icon: Icon(
                    Icons.tune_rounded,
                    size: 20,
                    color: activeFilters > 0
                        ? AppTheme.brandIndigo
                        : AppTheme.textPrimary,
                  ),
                  onPressed: () => _openTaskFilterSheet(provider),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.outlined(
                tooltip: 'Sort tasks',
                style: _toolbarBtnStyle(),
                icon: const Icon(Icons.sort_rounded, size: 20),
                onPressed: () => _openSortSheet<TaskSortField>(
                  title: 'Sort Tasks By',
                  values: TaskSortField.values,
                  selected: _taskSort,
                  labelOf: _taskSortLabel,
                  onSelected: (v) => setState(() => _taskSort = v),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _resultCountRow(
            filtered.length,
            provider.tasks.length,
            'tasks',
            _taskSortLabel(_taskSort),
          ),
          const SizedBox(height: 12),
          if (filtered.isEmpty)
            const EmptyStateView(
              icon: Icons.task_alt_outlined,
              title: 'No tasks found',
            )
          else
            ...filtered.map(
              (t) => FadeSlideIn(
                child: PremiumSurfaceCard(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  onTap: () {
                    showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (_) => TaskDetailSheet(task: t),
                    );
                  },
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              t.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14.5,
                              ),
                            ),
                          ),
                          StatusBadge(label: t.status),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        [
                          if (t.assigneeName.isNotEmpty) t.assigneeName,
                          '${t.progress.round()}%',
                          if (t.priority.isNotEmpty)
                            'Priority: ${t.priority}',
                          if (t.dueDate.isNotEmpty) 'Due ${t.dueDate}',
                        ].join(' • '),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textMuted,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          minHeight: 5,
                          value: (t.progress / 100).clamp(0.0, 1.0),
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

  Widget _buildStandupsList(AuthProvider auth, ProjectsProvider provider) {
    final q = _searchQuery.trim().toLowerCase();
    final filtered = provider.standups.where((s) {
      if (_blockersOnly &&
          s.blockers.trim().isEmpty &&
          s.blockerSeverity.toLowerCase() == 'none') {
        return false;
      }
      if (q.isNotEmpty) {
        return '${s.userName} ${s.yesterday} ${s.today} ${s.blockers} ${s.date}'
            .toLowerCase()
            .contains(q);
      }
      return true;
    }).toList();

    return RefreshIndicator(
      onRefresh: provider.fetchStandups,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SectionHeader(
            title: 'Daily Standups (${provider.standups.length})',
            subtitle: '${provider.blockerStandupsCount} entries with blockers',
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (auth.canManageProjects) ...[
                  OutlinedButton(
                    onPressed: provider.sendStandupReminders,
                    child: const Text('Remind'),
                  ),
                  const SizedBox(width: 8),
                ],
                FilledButton.icon(
                  onPressed: _showStandupDialog,
                  icon: const Icon(Icons.add_rounded, size: 17),
                  label: const Text('Submit'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _buildSearchBox('Search standups or blockers...'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              FilterChip(
                label: const Text('All'),
                selected: !_blockersOnly,
                onSelected: (_) => setState(() => _blockersOnly = false),
              ),
              FilterChip(
                label: Text('Blockers Only (${provider.blockerStandupsCount})'),
                selected: _blockersOnly,
                onSelected: (_) => setState(() => _blockersOnly = true),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (filtered.isEmpty)
            EmptyStateView(
              icon: Icons.forum_outlined,
              title: 'No standup entries found',
              actionLabel: 'Submit Standup',
              onAction: _showStandupDialog,
            )
          else
            ...filtered.map(
              (s) => PremiumSurfaceCard(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${s.userName.isNotEmpty ? s.userName : 'Standup'}${s.date.isNotEmpty ? ' • ${s.date}' : ''}',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        if (s.blockerSeverity.isNotEmpty &&
                            s.blockerSeverity != 'none')
                          StatusBadge(label: 'Blocker: ${s.blockerSeverity}'),
                      ],
                    ),
                    if (s.yesterday.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Yesterday: ${s.yesterday}',
                        style: const TextStyle(fontSize: 13),
                      ),
                    ],
                    if (s.today.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Today: ${s.today}',
                        style: const TextStyle(fontSize: 13),
                      ),
                    ],
                    if (s.blockers.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Blockers: ${s.blockers}',
                        style: const TextStyle(
                          color: AppTheme.accentRose,
                          fontWeight: FontWeight.w500,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTimeLogsList(ProjectsProvider provider) {
    final q = _searchQuery.trim().toLowerCase();
    final filtered = provider.timeLogs.where((tl) {
      if (q.isEmpty) return true;
      return '${tl.description} ${tl.projectName} ${tl.userName} ${tl.date}'
          .toLowerCase()
          .contains(q);
    }).toList();

    return RefreshIndicator(
      onRefresh: provider.fetchTimeLogs,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SectionHeader(
            title: 'Time Logs (${provider.timeLogs.length})',
            subtitle:
                '${provider.totalLoggedHours.toStringAsFixed(1)} total hours logged',
            trailing: FilledButton.icon(
              onPressed: _showTimeLogDialog,
              icon: const Icon(Icons.timer_outlined, size: 17),
              label: const Text('Log Time'),
            ),
          ),
          const SizedBox(height: 12),
          _buildSearchBox('Search time logs by project, user, or work...'),
          const SizedBox(height: 12),
          if (filtered.isEmpty)
            EmptyStateView(
              icon: Icons.timer_off_outlined,
              title: 'No time logs recorded',
              actionLabel: 'Log Time',
              onAction: _showTimeLogDialog,
            )
          else
            ...filtered.map(
              (tl) => PremiumSurfaceCard(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppTheme.brandCobalt.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${tl.hours}h',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppTheme.brandCobalt,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tl.description.isNotEmpty
                                ? tl.description
                                : tl.projectName,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          Text(
                            [
                              if (tl.date.isNotEmpty) tl.date,
                              if (tl.userName.isNotEmpty) tl.userName,
                              if (tl.projectName.isNotEmpty) tl.projectName,
                            ].join(' • '),
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded, size: 19),
                      onPressed: () => provider.deleteTimeLog(tl.id),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPlanningTab(ProjectsProvider p) {
    return RefreshIndicator(
      onRefresh: p.fetchPlanningEntities,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SectionHeader(title: 'Sprints (${p.sprints.length})'),
          const SizedBox(height: 8),
          if (p.sprints.isEmpty)
            const PremiumSurfaceCard(
              child: Text(
                'No sprints found.',
                style: TextStyle(color: AppTheme.textMuted),
              ),
            )
          else
            ...p.sprints
                .map((e) => GenericRecordCard(record: e, icon: Icons.bolt_rounded)),
          const SizedBox(height: 16),
          SectionHeader(title: 'Epics (${p.epics.length})'),
          const SizedBox(height: 8),
          if (p.epics.isEmpty)
            const PremiumSurfaceCard(
              child: Text(
                'No epics found.',
                style: TextStyle(color: AppTheme.textMuted),
              ),
            )
          else
            ...p.epics
                .map((e) => GenericRecordCard(record: e, icon: Icons.flag_rounded)),
          const SizedBox(height: 16),
          SectionHeader(title: 'Milestones (${p.milestones.length})'),
          const SizedBox(height: 8),
          if (p.milestones.isEmpty)
            const PremiumSurfaceCard(
              child: Text(
                'No milestones found.',
                style: TextStyle(color: AppTheme.textMuted),
              ),
            )
          else
            ...p.milestones.map(
              (e) => GenericRecordCard(
                record: e,
                icon: Icons.emoji_events_outlined,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildGovernanceTab(ProjectsProvider p) {
    return RefreshIndicator(
      onRefresh: p.fetchGovernanceEntities,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SectionHeader(title: 'Risks (${p.risks.length})'),
          const SizedBox(height: 8),
          if (p.risks.isEmpty)
            const PremiumSurfaceCard(
              child: Text(
                'No risks logged.',
                style: TextStyle(color: AppTheme.textMuted),
              ),
            )
          else
            ...p.risks.map(
              (e) => GenericRecordCard(
                record: e,
                icon: Icons.warning_amber_rounded,
              ),
            ),
          const SizedBox(height: 14),
          SectionHeader(
            title: 'Issues (${p.issues.length}) & Bugs (${p.bugs.length})',
          ),
          const SizedBox(height: 8),
          ...p.issues.map(
            (e) => GenericRecordCard(record: e, icon: Icons.error_outline),
          ),
          ...p.bugs.map(
            (e) => GenericRecordCard(record: e, icon: Icons.bug_report_outlined),
          ),
          const SizedBox(height: 14),
          SectionHeader(
            title:
                'Documents (${p.documents.length}) & Templates (${p.templates.length})',
          ),
          const SizedBox(height: 8),
          ...p.documents.map(
            (e) => GenericRecordCard(record: e, icon: Icons.description_outlined),
          ),
          ...p.templates.map(
            (e) => GenericRecordCard(record: e, icon: Icons.copy_all_rounded),
          ),
        ],
      ),
    );
  }

  // --- Filter & Sort Sheets ---
  Future<void> _openTaskFilterSheet(ProjectsProvider provider) async {
    String? tempStatus = _taskStatusFilter;
    String? tempPriority = _taskPriorityFilter;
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
                          'Filter Tasks',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => setModalState(() {
                          tempStatus = null;
                          tempPriority = null;
                        }),
                        child: const Text('Reset All'),
                      ),
                    ],
                  ),
                  if (provider.uniqueTaskStatuses.isNotEmpty) ...[
                    const SizedBox(height: 12),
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
                        ...provider.uniqueTaskStatuses.map(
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
                  if (provider.uniqueTaskPriorities.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    const Text(
                      'Priority',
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
                          selected: tempPriority == null,
                          onSelected: (_) =>
                              setModalState(() => tempPriority = null),
                        ),
                        ...provider.uniqueTaskPriorities.map(
                          (pr) => ChoiceChip(
                            label: Text(pr.toUpperCase()),
                            selected: tempPriority == pr,
                            onSelected: (_) =>
                                setModalState(() => tempPriority = pr),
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
                          _taskStatusFilter = tempStatus;
                          _taskPriorityFilter = tempPriority;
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
}
