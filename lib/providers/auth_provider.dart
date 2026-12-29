import 'package:flutter/foundation.dart';

import '../core/config/app_config.dart';
import '../core/network/api_client.dart';
import '../core/rbac/rbac_policy.dart';
import '../core/storage/secure_storage.dart';
import '../models/org_profile_model.dart';
import '../models/rbac_matrix_model.dart';
import '../models/user_model.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider({
    required this.apiClient,
    required this.storage,
  }) {
    apiClient.tokenProvider = () async => _token ?? await storage.getToken();
    apiClient.onUnauthorized = handleUnauthorized;
  }

  final ApiClient apiClient;
  final SecureStorageService storage;

  UserModel? _user;
  String? _token;
  String? _expiresAt;
  Map<String, dynamic>? _session;
  List<SessionInfo> _sessions = const [];
  List<UserModel> _availableUsers = const [];
  Map<String, dynamic> _preferences = const {};

  RbacMatrixModel _rbacMatrix = RbacMatrixModel.empty();
  OrgProfileModel _orgProfile = OrgProfileModel.defaults();

  bool _isInitialized = false;
  bool _isLoading = false;
  String? _errorMessage;
  int _sessionRevision = 0;

  UserModel? get user => _user;
  String? get token => _token;
  String? get expiresAt => _expiresAt;
  Map<String, dynamic>? get session => _session;
  List<SessionInfo> get sessions => _sessions;
  List<UserModel> get availableUsers => _availableUsers;
  Map<String, dynamic> get preferences => _preferences;
  RbacMatrixModel get rbacMatrix => _rbacMatrix;
  OrgProfileModel get orgProfile => _orgProfile;

  bool get isInitialized => _isInitialized;
  bool get isAuthenticated => _token != null && _token!.isNotEmpty && _user != null;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  int get sessionRevision => _sessionRevision;

  // --- RBAC Helper Getters ---
  String get canonicalRole => RbacPolicy.resolveCanonicalRole(_user);
  List<String> get allowedModules =>
      RbacPolicy.allowedModules(_user, matrix: _rbacMatrix);
  bool canAccessModule(String moduleId) =>
      RbacPolicy.canAccessModule(_user, moduleId, matrix: _rbacMatrix);
  List<String> get allowedHrTabs => RbacPolicy.allowedHrTabs(_user);
  bool canAccessHrTab(String tabId) => RbacPolicy.canAccessHrTab(_user, tabId);

  bool get isRegularEmployee => RbacPolicy.isRegularEmployee(_user);
  bool get isTopManagement => RbacPolicy.isTopManagement(_user);
  bool get isAdmin => RbacPolicy.isAdmin(_user);
  bool get isHrRole => RbacPolicy.isHrRole(_user);
  bool get isAccountingRole => RbacPolicy.isAccountingRole(_user);
  bool get isProjectLeadRole => RbacPolicy.isProjectLeadRole(_user);

  bool get canManageProjects =>
      RbacPolicy.canManageProjects(_user, matrix: _rbacMatrix);
  bool get canViewProjectFinancials =>
      RbacPolicy.canViewProjectFinancials(_user);
  bool get canApproveHrRequests => RbacPolicy.canApproveHrRequests(_user);
  bool get canManageHrRecords => RbacPolicy.canManageHrRecords(_user);
  bool get canViewPayroll => RbacPolicy.canViewPayroll(_user);
  bool get canApproveReimbursementHr =>
      RbacPolicy.canApproveReimbursementHr(_user);
  bool get canSettleReimbursementFinance =>
      RbacPolicy.canSettleReimbursementFinance(_user);
  bool get canViewAllFinancialTransactions =>
      RbacPolicy.canViewAllFinancialTransactions(_user);
  bool get canSwitchUsers => RbacPolicy.canSwitchUsers(_user);

  bool hasPermission(String action, String moduleId, {bool fallback = false}) {
    return RbacPolicy.hasMatrixPermission(
      _user,
      action: action,
      moduleId: moduleId,
      matrix: _rbacMatrix,
      fallback: fallback,
    );
  }

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  /// App bootstrap: loads saved server URL override, public RBAC matrix & Org profile, then restores session.
  Future<void> bootstrap() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final savedBaseUrl = await storage.getApiBaseUrl();
    if (savedBaseUrl != null && savedBaseUrl.isNotEmpty) {
      AppConfig.setOverrideBaseUrl(savedBaseUrl);
    }

    await Future.wait([
      loadPublicRbacMatrix(),
      loadPublicOrgProfile(),
    ]);

    try {
      final storedToken = await storage.getToken();
      final storedUser = await storage.getUserJson();
      final storedSession = await storage.getSessionJson();
      _expiresAt = await storage.getExpiresAt();

      if (storedToken != null && storedToken.isNotEmpty) {
        _token = storedToken;
        apiClient.setToken(storedToken);
        if (storedUser != null) {
          _user = UserModel.fromJson(storedUser);
        }
        _session = storedSession;
        // Validate live session against /api/auth/me
        try {
          final meResponse = await apiClient.get('/api/auth/me');
          final userMap = ApiClient.extractMap(
            meResponse,
            preferredKeys: ['user', 'profile'],
          );
          if (userMap.isNotEmpty) {
            _user = UserModel.fromJson(userMap);
            await storage.saveUserJson(_user!.toJson());
          }
          _sessionRevision++;
        } on UnauthorizedException {
          await _clearLocalSession();
        } catch (_) {
          // Keep cached session if server is temporarily unreachable, unless no cached user exists
          if (_user == null) {
            await _clearLocalSession();
          }
        }
      }
    } finally {
      _isInitialized = true;
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> setServerBaseUrl(String? url) async {
    AppConfig.setOverrideBaseUrl(url);
    await storage.saveApiBaseUrl(url);
    _errorMessage = null;
    notifyListeners();
    await Future.wait([
      loadPublicRbacMatrix(),
      loadPublicOrgProfile(),
    ]);
  }

  Future<void> loadPublicRbacMatrix() async {
    try {
      final res = await apiClient.get('/api/rbac/matrix', requiresAuth: false);
      _rbacMatrix = RbacMatrixModel.fromJson(res);
      notifyListeners();
    } catch (_) {
      // Fallback to canonical policy defaults when matrix endpoint is unreachable
    }
  }

  Future<void> loadPublicOrgProfile() async {
    try {
      final res = await apiClient.get('/api/org/profile', requiresAuth: false);
      final map = ApiClient.extractMap(res, preferredKeys: ['profile', 'org', 'organization']);
      if (map.isNotEmpty) {
        _orgProfile = OrgProfileModel.fromJson(map);
        notifyListeners();
      }
    } catch (_) {
      // Keep default YBOS branding if unreachable
    }
  }

  Future<bool> login({
    required String email,
    required String password,
    bool rememberMe = true,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final res = await apiClient.post(
        '/api/auth/login',
        requiresAuth: false,
        body: {
          'email': email.trim(),
          'password': password,
          'rememberMe': rememberMe,
        },
      );
      if (res is! Map) {
        throw ApiException(message: 'Unexpected login response format.');
      }
      final map = Map<String, dynamic>.from(res);
      final token = (map['token'] ?? map['accessToken'] ?? '').toString();
      if (token.isEmpty) {
        final msg = (map['error'] ?? map['message'] ?? 'Login failed').toString();
        throw ApiException(message: msg);
      }

      final userRaw = map['user'] is Map
          ? Map<String, dynamic>.from(map['user'] as Map)
          : ApiClient.extractMap(map, preferredKeys: ['user', 'profile']);
      final sessionRaw =
          map['session'] is Map ? Map<String, dynamic>.from(map['session'] as Map) : null;
      final expiresAt = map['expiresAt']?.toString();

      await _applySession(
        token: token,
        user: UserModel.fromJson(userRaw),
        expiresAt: expiresAt,
        session: sessionRaw,
      );

      // Refresh RBAC matrix & org profile after login
      await Future.wait([
        loadPublicRbacMatrix(),
        loadPublicOrgProfile(),
      ]);

      return true;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Self-signup strictly enforces Employee default role in UI.
  Future<bool> register({
    required String name,
    required String email,
    required String password,
    String? department,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final res = await apiClient.post(
        '/api/auth/register',
        requiresAuth: false,
        body: {
          'name': name.trim(),
          'email': email.trim(),
          'password': password,
          'role': RbacPolicy.roleEmployee,
          if (department != null && department.trim().isNotEmpty)
            'department': department.trim(),
        },
      );
      if (res is Map) {
        final map = Map<String, dynamic>.from(res);
        final token = (map['token'] ?? map['accessToken'] ?? '').toString();
        final userRaw = map['user'] is Map
            ? Map<String, dynamic>.from(map['user'] as Map)
            : <String, dynamic>{};
        if (token.isNotEmpty && userRaw.isNotEmpty) {
          await _applySession(
            token: token,
            user: UserModel.fromJson(userRaw),
            expiresAt: map['expiresAt']?.toString(),
            session: map['session'] is Map
                ? Map<String, dynamic>.from(map['session'] as Map)
                : null,
          );
          return true;
        }
      }
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await apiClient.post(
        '/api/auth/change-password',
        body: {
          'currentPassword': currentPassword,
          'newPassword': newPassword,
        },
      );
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchSwitchableUsers() async {
    if (!canSwitchUsers) return;
    try {
      final res = await apiClient.get('/api/users');
      final list = ApiClient.extractList(res, preferredKeys: ['users']);
      _availableUsers = list.map(UserModel.fromJson).toList();
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<bool> switchUser(String userId) async {
    if (!canSwitchUsers) {
      _errorMessage = 'Access Restricted: Only administrators can switch users.';
      notifyListeners();
      return false;
    }
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final res = await apiClient.post(
        '/api/auth/switch-user',
        body: {'userId': userId},
      );
      if (res is Map) {
        final map = Map<String, dynamic>.from(res);
        final token = (map['token'] ?? _token ?? '').toString();
        final userRaw = map['user'] is Map
            ? Map<String, dynamic>.from(map['user'] as Map)
            : ApiClient.extractMap(map, preferredKeys: ['user']);
        if (token.isNotEmpty && userRaw.isNotEmpty) {
          await _applySession(
            token: token,
            user: UserModel.fromJson(userRaw),
            expiresAt: map['expiresAt']?.toString(),
            session: map['session'] is Map
                ? Map<String, dynamic>.from(map['session'] as Map)
                : null,
          );
          return true;
        }
      }
      return false;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchSessions() async {
    try {
      final res = await apiClient.get('/api/auth/sessions');
      final list = ApiClient.extractList(res, preferredKeys: ['sessions']);
      _sessions = list.map(SessionInfo.fromJson).toList();
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<bool> revokeSession(String sessionId) async {
    try {
      await apiClient.delete('/api/auth/sessions/$sessionId');
      await fetchSessions();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> revokeAllSessions() async {
    try {
      await apiClient.post('/api/auth/sessions/revoke-all');
      await _clearLocalSession();
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<void> fetchPreferences() async {
    try {
      final res = await apiClient.get('/api/users/me/preferences');
      _preferences = ApiClient.extractMap(res, preferredKeys: ['preferences']);
      notifyListeners();
    } catch (_) {}
  }

  Future<bool> updatePreferences(Map<String, dynamic> prefs) async {
    try {
      final res = await apiClient.put('/api/users/me/preferences', body: prefs);
      _preferences = ApiClient.extractMap(res, preferredKeys: ['preferences']);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateOrgProfile(Map<String, dynamic> payload) async {
    if (!isAdmin) {
      _errorMessage = 'Access Restricted: Only administrators can update organization profile.';
      notifyListeners();
      return false;
    }
    try {
      final res = await apiClient.put('/api/org/profile', body: payload);
      final map = ApiClient.extractMap(res, preferredKeys: ['profile', 'org']);
      if (map.isNotEmpty) {
        _orgProfile = OrgProfileModel.fromJson(map);
      } else {
        await loadPublicOrgProfile();
      }
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    try {
      if (_token != null && _token!.isNotEmpty) {
        await apiClient.post('/api/auth/logout');
      }
    } catch (_) {
      // Clear local session regardless of network errors during logout
    } finally {
      await _clearLocalSession();
      notifyListeners();
    }
  }

  Future<void> handleUnauthorized() async {
    await _clearLocalSession();
    _errorMessage = 'Session expired. Please sign in again.';
    notifyListeners();
  }

  Future<void> _applySession({
    required String token,
    required UserModel user,
    String? expiresAt,
    Map<String, dynamic>? session,
  }) async {
    _token = token;
    _user = user;
    _expiresAt = expiresAt;
    _session = session;
    _sessions = const [];
    _availableUsers = const [];
    _preferences = const {};
    apiClient.setToken(token);
    await storage.saveToken(token, expiresAt: expiresAt);
    await storage.saveUserJson(user.toJson());
    await storage.saveSessionJson(session);
    _sessionRevision++;
  }

  Future<void> _clearLocalSession() async {
    _token = null;
    _user = null;
    _expiresAt = null;
    _session = null;
    _sessions = const [];
    _availableUsers = const [];
    _preferences = const {};
    apiClient.setToken(null);
    await storage.clearAuth();
    _sessionRevision++;
  }
}
