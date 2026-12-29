import '../core/network/api_client.dart';
import '../models/project_model.dart';
import '../models/standup_model.dart';
import '../models/task_comment_model.dart';
import '../models/task_model.dart';
import '../models/time_log_model.dart';
import 'base_provider.dart';

enum ProjectSortField {
  nameAsc,
  progressHighToLow,
  progressLowToHigh,
  endDateSoonest,
  statusAsc,
}

enum TaskSortField {
  dueDateSoonest,
  priorityHighToLow,
  progressHighToLow,
  titleAsc,
  statusAsc,
}

class ProjectsProvider extends BaseDomainProvider {
  ProjectsProvider(super.apiClient);

  List<ProjectModel> _projects = const [];
  List<Map<String, dynamic>> _portfolios = const [];
  List<Map<String, dynamic>> _programs = const [];
  List<Map<String, dynamic>> _epics = const [];
  List<Map<String, dynamic>> _sprints = const [];
  List<Map<String, dynamic>> _milestones = const [];
  List<TaskModel> _tasks = const [];
  final Map<String, List<TaskCommentModel>> _commentsByTask = {};
  List<StandupModel> _standups = const [];
  List<TimeLogModel> _timeLogs = const [];
  List<Map<String, dynamic>> _risks = const [];
  List<Map<String, dynamic>> _issues = const [];
  List<Map<String, dynamic>> _bugs = const [];
  List<Map<String, dynamic>> _documents = const [];
  List<Map<String, dynamic>> _allocations = const [];
  List<Map<String, dynamic>> _templates = const [];
  List<Map<String, dynamic>> _deliverables = const [];
  List<Map<String, dynamic>> _releases = const [];
  Map<String, dynamic> _criticalPath = const {};

  List<ProjectModel> get projects => _projects;
  List<Map<String, dynamic>> get portfolios => _portfolios;
  List<Map<String, dynamic>> get programs => _programs;
  List<Map<String, dynamic>> get epics => _epics;
  List<Map<String, dynamic>> get sprints => _sprints;
  List<Map<String, dynamic>> get milestones => _milestones;
  List<TaskModel> get tasks => _tasks;
  List<TaskCommentModel> commentsForTask(String taskId) =>
      _commentsByTask[taskId] ?? const [];
  List<StandupModel> get standups => _standups;
  List<TimeLogModel> get timeLogs => _timeLogs;
  List<Map<String, dynamic>> get risks => _risks;
  List<Map<String, dynamic>> get issues => _issues;
  List<Map<String, dynamic>> get bugs => _bugs;
  List<Map<String, dynamic>> get documents => _documents;
  List<Map<String, dynamic>> get allocations => _allocations;
  List<Map<String, dynamic>> get templates => _templates;
  List<Map<String, dynamic>> get deliverables => _deliverables;
  List<Map<String, dynamic>> get releases => _releases;
  Map<String, dynamic> get criticalPath => _criticalPath;

  // --- Computed Live Project Summaries (strictly from real API records) ---
  int get activeProjectsCount => _projects
      .where((p) {
        final s = p.status.toLowerCase();
        return !s.contains('complet') && !s.contains('archiv') && !s.contains('cancel');
      })
      .length;

  double get averageProjectProgress => _projects.isEmpty
      ? 0.0
      : _projects.fold<double>(0, (s, p) => s + p.progress) / _projects.length;

  double get totalProjectsBudget =>
      _projects.fold<double>(0, (s, p) => s + (p.budget ?? 0));

  double get totalProjectsSpent =>
      _projects.fold<double>(0, (s, p) => s + (p.spent ?? 0));

  int get completedTasksCount => _tasks
      .where((t) {
        final s = t.status.toLowerCase();
        return s == 'done' || s.contains('complet');
      })
      .length;

  int get inProgressTasksCount => _tasks
      .where((t) => t.status.toLowerCase().contains('progress'))
      .length;

  int get blockedTasksCount => _tasks
      .where((t) => t.status.toLowerCase().contains('block'))
      .length;

  double get totalLoggedHours =>
      _timeLogs.fold<double>(0, (s, tl) => s + tl.hours);

  int get blockerStandupsCount => _standups
      .where((s) =>
          s.blockers.trim().isNotEmpty ||
          (s.blockerSeverity.toLowerCase() != 'none' &&
              s.blockerSeverity.trim().isNotEmpty))
      .length;

  List<String> get uniqueProjectStatuses {
    final set = <String>{};
    for (final p in _projects) {
      if (p.status.trim().isNotEmpty) set.add(p.status.trim());
    }
    return set.toList()..sort();
  }

  List<String> get uniqueTaskStatuses {
    final set = <String>{};
    for (final t in _tasks) {
      if (t.status.trim().isNotEmpty) set.add(t.status.trim());
    }
    return set.toList()..sort();
  }

  List<String> get uniqueTaskPriorities {
    final set = <String>{};
    for (final t in _tasks) {
      if (t.priority.trim().isNotEmpty) set.add(t.priority.trim());
    }
    return set.toList()..sort();
  }

  List<ProjectModel> filterAndSortProjects({
    String query = '',
    String? statusFilter,
    ProjectSortField sortBy = ProjectSortField.nameAsc,
  }) {
    final q = query.trim().toLowerCase();
    final filtered = _projects.where((pr) {
      if (statusFilter != null &&
          statusFilter.isNotEmpty &&
          pr.status.toLowerCase() != statusFilter.toLowerCase()) {
        return false;
      }
      if (q.isNotEmpty) {
        final haystack = [
          pr.name,
          pr.code,
          pr.description,
          pr.managerName,
          pr.clientName,
          pr.status,
        ].join(' ').toLowerCase();
        if (!haystack.contains(q)) return false;
      }
      return true;
    }).toList();

    filtered.sort((a, b) {
      return switch (sortBy) {
        ProjectSortField.nameAsc =>
          a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        ProjectSortField.progressHighToLow => b.progress.compareTo(a.progress),
        ProjectSortField.progressLowToHigh => a.progress.compareTo(b.progress),
        ProjectSortField.endDateSoonest => a.endDate.compareTo(b.endDate),
        ProjectSortField.statusAsc =>
          a.status.toLowerCase().compareTo(b.status.toLowerCase()),
      };
    });
    return filtered;
  }

  static int _priorityRank(String priority) {
    return switch (priority.toLowerCase()) {
      'critical' => 4,
      'high' => 3,
      'medium' => 2,
      'low' => 1,
      _ => 0,
    };
  }

  List<TaskModel> filterAndSortTasks({
    String query = '',
    String? statusFilter,
    String? priorityFilter,
    TaskSortField sortBy = TaskSortField.dueDateSoonest,
  }) {
    final q = query.trim().toLowerCase();
    final filtered = _tasks.where((t) {
      if (statusFilter != null &&
          statusFilter.isNotEmpty &&
          t.status.toLowerCase() != statusFilter.toLowerCase()) {
        return false;
      }
      if (priorityFilter != null &&
          priorityFilter.isNotEmpty &&
          t.priority.toLowerCase() != priorityFilter.toLowerCase()) {
        return false;
      }
      if (q.isNotEmpty) {
        final haystack = [
          t.title,
          t.description,
          t.assigneeName,
          t.projectName,
          t.status,
          t.priority,
        ].join(' ').toLowerCase();
        if (!haystack.contains(q)) return false;
      }
      return true;
    }).toList();

    filtered.sort((a, b) {
      return switch (sortBy) {
        TaskSortField.dueDateSoonest => a.dueDate.compareTo(b.dueDate),
        TaskSortField.priorityHighToLow =>
          _priorityRank(b.priority).compareTo(_priorityRank(a.priority)),
        TaskSortField.progressHighToLow => b.progress.compareTo(a.progress),
        TaskSortField.titleAsc =>
          a.title.toLowerCase().compareTo(b.title.toLowerCase()),
        TaskSortField.statusAsc =>
          a.status.toLowerCase().compareTo(b.status.toLowerCase()),
      };
    });
    return filtered;
  }

  @override
  void resetState() {
    _projects = const [];
    _portfolios = const [];
    _programs = const [];
    _epics = const [];
    _sprints = const [];
    _milestones = const [];
    _tasks = const [];
    _commentsByTask.clear();
    _standups = const [];
    _timeLogs = const [];
    _risks = const [];
    _issues = const [];
    _bugs = const [];
    _documents = const [];
    _allocations = const [];
    _templates = const [];
    _deliverables = const [];
    _releases = const [];
    _criticalPath = const {};
  }

  Future<void> fetchProjects() async {
    await runSafe(() async {
      final res = await apiClient.get('/api/projects/list');
      _projects = ApiClient.extractList(res, preferredKeys: ['projects'])
          .map(ProjectModel.fromJson)
          .toList();
    });
  }

  Future<void> fetchTasks({String? projectId}) async {
    await runSafe(() async {
      final res = await apiClient.get(
        '/api/projects/tasks',
        query: projectId != null ? {'projectId': projectId} : null,
      );
      _tasks = ApiClient.extractList(res, preferredKeys: ['tasks'])
          .map(TaskModel.fromJson)
          .toList();
    });
  }

  Future<void> fetchPlanningEntities() async {
    await runSafe(() async {
      final results = await Future.wait([
        apiClient.get('/api/projects/portfolios').catchError((_) => null),
        apiClient.get('/api/projects/programs').catchError((_) => null),
        apiClient.get('/api/projects/epics').catchError((_) => null),
        apiClient.get('/api/projects/sprints').catchError((_) => null),
        apiClient.get('/api/projects/milestones').catchError((_) => null),
      ]);
      _portfolios = ApiClient.extractList(results[0], preferredKeys: ['portfolios']);
      _programs = ApiClient.extractList(results[1], preferredKeys: ['programs']);
      _epics = ApiClient.extractList(results[2], preferredKeys: ['epics']);
      _sprints = ApiClient.extractList(results[3], preferredKeys: ['sprints']);
      _milestones = ApiClient.extractList(results[4], preferredKeys: ['milestones']);
    });
  }

  Future<void> fetchGovernanceEntities() async {
    await runSafe(() async {
      final results = await Future.wait([
        apiClient.get('/api/projects/risks').catchError((_) => null),
        apiClient.get('/api/projects/issues').catchError((_) => null),
        apiClient.get('/api/projects/bugs').catchError((_) => null),
        apiClient.get('/api/projects/documents').catchError((_) => null),
        apiClient.get('/api/projects/allocations').catchError((_) => null),
        apiClient.get('/api/projects/templates').catchError((_) => null),
        apiClient.get('/api/projects/deliverables').catchError((_) => null),
        apiClient.get('/api/projects/releases').catchError((_) => null),
      ]);
      _risks = ApiClient.extractList(results[0], preferredKeys: ['risks']);
      _issues = ApiClient.extractList(results[1], preferredKeys: ['issues']);
      _bugs = ApiClient.extractList(results[2], preferredKeys: ['bugs']);
      _documents = ApiClient.extractList(results[3], preferredKeys: ['documents']);
      _allocations = ApiClient.extractList(results[4], preferredKeys: ['allocations']);
      _templates = ApiClient.extractList(results[5], preferredKeys: ['templates']);
      _deliverables = ApiClient.extractList(results[6], preferredKeys: ['deliverables']);
      _releases = ApiClient.extractList(results[7], preferredKeys: ['releases']);
    });
  }

  Future<void> fetchCriticalPath() async {
    await runSafe(() async {
      final res = await apiClient.get('/api/projects/critical-path-analysis');
      _criticalPath = ApiClient.extractMap(res);
    });
  }

  Future<bool> createTask(Map<String, dynamic> payload) async {
    if (auth?.canManageProjects != true) {
      setError(ForbiddenException(
        message: 'Access Restricted: Only Project Leads or Management can create tasks.',
      ));
      return false;
    }
    final result = await runSafe(() async {
      await apiClient.post('/api/projects/tasks', body: payload);
      await fetchTasks();
      return true;
    });
    return result ?? false;
  }

  /// Updates a task.
  /// - For regular Employee: ONLY sends `{ status, progress, subtasks, checklists, loggedHours }`
  ///   and only on tasks assigned to the employee.
  /// - For Project Lead / Management: supports full task updates.
  Future<bool> updateTask(
    TaskModel task,
    Map<String, dynamic> updates,
  ) async {
    final currentUser = auth?.user;
    if (currentUser == null) return false;

    Map<String, dynamic> bodyToSend;
    if (auth!.isRegularEmployee) {
      final assigned = task.isAssignedTo(
        userId: currentUser.id,
        userName: currentUser.name,
        userEmail: currentUser.email,
        employeeId: currentUser.employeeId,
      );
      if (!assigned) {
        setError(ForbiddenException(
          message: 'Access Restricted: You can only update tasks assigned to you.',
        ));
        return false;
      }
      const allowedKeys = {
        'status',
        'progress',
        'subtasks',
        'checklists',
        'loggedHours',
      };
      bodyToSend = {
        for (final entry in updates.entries)
          if (allowedKeys.contains(entry.key)) entry.key: entry.value,
      };
    } else {
      bodyToSend = Map<String, dynamic>.from(updates);
    }

    final result = await runSafe(() async {
      await apiClient.put('/api/projects/tasks/${task.id}', body: bodyToSend);
      await fetchTasks();
      return true;
    });
    return result ?? false;
  }

  Future<bool> deleteTask(String taskId) async {
    if (auth?.canManageProjects != true) {
      setError(ForbiddenException(
        message: 'Access Restricted: Only Project Leads or Management can delete tasks.',
      ));
      return false;
    }
    final result = await runSafe(() async {
      await apiClient.delete('/api/projects/tasks/$taskId');
      await fetchTasks();
      return true;
    });
    return result ?? false;
  }

  // --- Task Comments ---
  Future<void> fetchTaskComments(String taskId) async {
    await runSafe(() async {
      final res = await apiClient.get('/api/projects/tasks/$taskId/comments');
      _commentsByTask[taskId] =
          ApiClient.extractList(res, preferredKeys: ['comments'])
              .map(TaskCommentModel.fromJson)
              .toList();
    });
  }

  Future<bool> postTaskComment(String taskId, String content) async {
    final trimmed = content.trim();
    if (trimmed.isEmpty) return false;
    final result = await runSafe(() async {
      await apiClient.post(
        '/api/projects/tasks/$taskId/comments',
        body: {'content': trimmed, 'text': trimmed, 'comment': trimmed},
      );
      await fetchTaskComments(taskId);
      return true;
    });
    return result ?? false;
  }

  Future<bool> deleteTaskComment(String taskId, String commentId) async {
    final result = await runSafe(() async {
      await apiClient.delete('/api/projects/tasks/$taskId/comments/$commentId');
      await fetchTaskComments(taskId);
      return true;
    });
    return result ?? false;
  }

  // --- Standups ---
  Future<void> fetchStandups() async {
    await runSafe(() async {
      final res = await apiClient.get('/api/projects/standups');
      _standups = ApiClient.extractList(res, preferredKeys: ['standups'])
          .map(StandupModel.fromJson)
          .toList();
    });
  }

  Future<bool> submitStandup({
    String? projectId,
    required String yesterday,
    required String today,
    String blockers = '',
    String blockerSeverity = 'none',
  }) async {
    final result = await runSafe(() async {
      await apiClient.post(
        '/api/projects/standups',
        body: {
          if (projectId != null && projectId.isNotEmpty) 'projectId': projectId,
          'yesterday': yesterday.trim(),
          'today': today.trim(),
          'blockers': blockers.trim(),
          'blockerSeverity': blockerSeverity,
        },
      );
      await fetchStandups();
      return true;
    });
    return result ?? false;
  }

  Future<bool> sendStandupReminders() async {
    final result = await runSafe(() async {
      await apiClient.post('/api/projects/standups/remind');
      return true;
    });
    return result ?? false;
  }

  // --- Time Logs ---
  Future<void> fetchTimeLogs() async {
    await runSafe(() async {
      final res = await apiClient.get('/api/projects/timelogs');
      _timeLogs = ApiClient.extractList(res, preferredKeys: ['timelogs', 'timeLogs'])
          .map(TimeLogModel.fromJson)
          .toList();
    });
  }

  Future<bool> submitTimeLog({
    required String projectId,
    String? taskId,
    required String date,
    required double hours,
    required String description,
    bool billable = false,
  }) async {
    final result = await runSafe(() async {
      await apiClient.post(
        '/api/projects/timelogs',
        body: {
          'projectId': projectId,
          if (taskId != null && taskId.isNotEmpty) 'taskId': taskId,
          'date': date,
          'hours': hours,
          'description': description.trim(),
          'billable': billable,
        },
      );
      await fetchTimeLogs();
      return true;
    });
    return result ?? false;
  }

  Future<bool> deleteTimeLog(String id) async {
    final result = await runSafe(() async {
      await apiClient.delete('/api/projects/timelogs/$id');
      await fetchTimeLogs();
      return true;
    });
    return result ?? false;
  }
}
