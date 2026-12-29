import '../core/network/api_client.dart';
import '../models/user_model.dart';
import 'base_provider.dart';

class ConfigProvider extends BaseDomainProvider {
  ConfigProvider(super.apiClient);

  List<Map<String, dynamic>> _workShifts = const [];
  List<Map<String, dynamic>> _leaveTypes = const [];
  List<Map<String, dynamic>> _systemParameters = const [];
  List<Map<String, dynamic>> _dropdownGroups = const [];
  List<Map<String, dynamic>> _roles = const [];
  List<UserModel> _users = const [];
  List<Map<String, dynamic>> _auditLogs = const [];
  List<Map<String, dynamic>> _vulnerabilities = const [];
  Map<String, dynamic> _databaseStatus = const {};
  Map<String, dynamic> _complianceExport = const {};

  // AI Copilot & Analytics
  final List<Map<String, String>> _copilotMessages = [];
  List<Map<String, dynamic>> _aiDigests = const [];
  Map<String, dynamic> _aiUsage = const {};
  List<Map<String, dynamic>> _aiPrompts = const [];
  List<Map<String, dynamic>> _aiKnowledge = const [];
  List<Map<String, dynamic>> _aiQueue = const [];

  List<Map<String, dynamic>> get workShifts => _workShifts;
  List<Map<String, dynamic>> get leaveTypes => _leaveTypes;
  List<Map<String, dynamic>> get systemParameters => _systemParameters;
  List<Map<String, dynamic>> get dropdownGroups => _dropdownGroups;
  List<Map<String, dynamic>> get roles => _roles;
  List<UserModel> get users => _users;
  List<Map<String, dynamic>> get auditLogs => _auditLogs;
  List<Map<String, dynamic>> get vulnerabilities => _vulnerabilities;
  Map<String, dynamic> get databaseStatus => _databaseStatus;
  Map<String, dynamic> get complianceExport => _complianceExport;

  List<Map<String, String>> get copilotMessages =>
      List.unmodifiable(_copilotMessages);
  List<Map<String, dynamic>> get aiDigests => _aiDigests;
  Map<String, dynamic> get aiUsage => _aiUsage;
  List<Map<String, dynamic>> get aiPrompts => _aiPrompts;
  List<Map<String, dynamic>> get aiKnowledge => _aiKnowledge;
  List<Map<String, dynamic>> get aiQueue => _aiQueue;

  @override
  void resetState() {
    _workShifts = const [];
    _leaveTypes = const [];
    _systemParameters = const [];
    _dropdownGroups = const [];
    _roles = const [];
    _users = const [];
    _auditLogs = const [];
    _vulnerabilities = const [];
    _databaseStatus = const {};
    _complianceExport = const {};
    _copilotMessages.clear();
    _aiDigests = const [];
    _aiUsage = const {};
    _aiPrompts = const [];
    _aiKnowledge = const [];
    _aiQueue = const [];
  }

  Future<void> fetchConfigs() async {
    await runSafe(() async {
      final results = await Future.wait([
        apiClient.get('/api/configs/work-shifts').catchError((_) => null),
        apiClient.get('/api/configs/leave-types').catchError((_) => null),
        apiClient.get('/api/configs/system-parameters').catchError((_) => null),
        apiClient.get('/api/configs/dropdown-groups').catchError((_) => null),
        apiClient.get('/api/rbac/roles').catchError((_) => null),
      ]);
      _workShifts = ApiClient.extractList(results[0], preferredKeys: ['workShifts', 'shifts']);
      _leaveTypes = ApiClient.extractList(results[1], preferredKeys: ['leaveTypes']);
      _systemParameters = ApiClient.extractList(results[2], preferredKeys: ['parameters', 'systemParameters']);
      _dropdownGroups = ApiClient.extractList(results[3], preferredKeys: ['groups', 'dropdownGroups']);
      _roles = ApiClient.extractList(results[4], preferredKeys: ['roles']);
    });
  }

  Future<bool> createLeaveType(Map<String, dynamic> payload) async {
    final res = await runSafe(() async {
      await apiClient.post('/api/configs/leave-types', body: payload);
      await fetchConfigs();
      return true;
    });
    return res ?? false;
  }

  Future<bool> createWorkShift(Map<String, dynamic> payload) async {
    final res = await runSafe(() async {
      await apiClient.post('/api/configs/work-shifts', body: payload);
      await fetchConfigs();
      return true;
    });
    return res ?? false;
  }

  Future<void> fetchAdminSettings() async {
    await runSafe(() async {
      final results = await Future.wait([
        apiClient.get('/api/users').catchError((_) => null),
        apiClient.get('/api/security/audit-logs').catchError((_) => null),
        apiClient.get('/api/security/vulnerabilities').catchError((_) => null),
        apiClient.get('/api/database/status').catchError((_) => null),
      ]);
      _users = ApiClient.extractList(results[0], preferredKeys: ['users'])
          .map(UserModel.fromJson)
          .toList();
      _auditLogs = ApiClient.extractList(results[1], preferredKeys: ['logs', 'auditLogs']);
      _vulnerabilities = ApiClient.extractList(results[2], preferredKeys: ['vulnerabilities', 'findings']);
      _databaseStatus = ApiClient.extractMap(results[3]);
    });
  }

  Future<bool> syncEmployeesToUsers() async {
    final res = await runSafe(() async {
      await apiClient.post('/api/users/sync-employees');
      await fetchAdminSettings();
      return true;
    });
    return res ?? false;
  }

  Future<bool> runSecurityScan() async {
    final res = await runSafe(() async {
      await apiClient.post('/api/security/scan');
      await fetchAdminSettings();
      return true;
    });
    return res ?? false;
  }

  Future<void> fetchComplianceExport() async {
    await runSafe(() async {
      final res = await apiClient.get('/api/reports/compliance-export');
      _complianceExport = ApiClient.extractMap(res);
    });
  }

  // --- AI Copilot ---
  Future<void> sendCopilotMessage(String prompt, {String? context}) async {
    final trimmed = prompt.trim();
    if (trimmed.isEmpty) return;
    _copilotMessages.add({'role': 'user', 'content': trimmed});
    notifyListeners();

    await runSafe(() async {
      final res = await apiClient.post(
        '/api/ai/copilot',
        body: {
          'message': trimmed,
          'prompt': trimmed,
          if (context != null && context.isNotEmpty) 'context': context,
        },
      );
      String reply = '';
      if (res is Map) {
        reply = (res['reply'] ??
                res['response'] ??
                res['answer'] ??
                res['message'] ??
                res['content'] ??
                res['text'] ??
                '')
            .toString();
      } else if (res is String) {
        reply = res;
      }
      if (reply.isNotEmpty) {
        _copilotMessages.add({'role': 'assistant', 'content': reply});
      }
    });
  }

  void clearCopilotChat() {
    _copilotMessages.clear();
    notifyListeners();
  }

  Future<void> fetchAiWorkspace() async {
    await runSafe(() async {
      final results = await Future.wait([
        apiClient.get('/api/ai/digests').catchError((_) => null),
        apiClient.get('/api/ai/analytics/usage').catchError((_) => null),
        apiClient.get('/api/ai/prompts').catchError((_) => null),
        apiClient.get('/api/ai/knowledge').catchError((_) => null),
        apiClient.get('/api/ai/queue').catchError((_) => null),
      ]);
      _aiDigests = ApiClient.extractList(results[0], preferredKeys: ['digests']);
      _aiUsage = ApiClient.extractMap(results[1]);
      _aiPrompts = ApiClient.extractList(results[2], preferredKeys: ['prompts']);
      _aiKnowledge = ApiClient.extractList(results[3], preferredKeys: ['knowledge', 'items']);
      _aiQueue = ApiClient.extractList(results[4], preferredKeys: ['queue', 'tasks']);
    });
  }

  Future<bool> generateAiDigest() async {
    final res = await runSafe(() async {
      await apiClient.post('/api/ai/digests/generate');
      await fetchAiWorkspace();
      return true;
    });
    return res ?? false;
  }

  Future<String?> runReportsInsights(String query) async {
    return runSafe<String>(() async {
      final res = await apiClient.post(
        '/api/ai/reports-insights',
        body: {'query': query, 'prompt': query},
      );
      if (res is Map) {
        return (res['insights'] ??
                res['summary'] ??
                res['response'] ??
                res['message'] ??
                res.toString())
            .toString();
      }
      return res?.toString() ?? '';
    });
  }
}
