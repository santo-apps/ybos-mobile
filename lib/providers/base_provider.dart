import 'package:flutter/foundation.dart';

import '../core/network/api_client.dart';
import 'auth_provider.dart';

abstract class BaseDomainProvider extends ChangeNotifier {
  BaseDomainProvider(this.apiClient);

  final ApiClient apiClient;

  AuthProvider? _auth;
  int _lastSessionRevision = -1;
  bool _isLoading = false;
  String? _errorMessage;
  bool _isForbidden = false;

  AuthProvider? get auth => _auth;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isForbidden => _isForbidden;

  void syncAuth(AuthProvider auth) {
    _auth = auth;
    if (_lastSessionRevision != auth.sessionRevision || !auth.isAuthenticated) {
      _lastSessionRevision = auth.sessionRevision;
      resetState();
    }
  }

  /// Subclasses clear all cached lists/maps when user logs out or switches.
  @protected
  void resetState();

  void clearError() {
    if (_errorMessage != null || _isForbidden) {
      _errorMessage = null;
      _isForbidden = false;
      notifyListeners();
    }
  }

  @protected
  void setLoading(bool value) {
    if (_isLoading != value) {
      _isLoading = value;
      notifyListeners();
    }
  }

  @protected
  void setError(Object error) {
    if (error is ForbiddenException) {
      _isForbidden = true;
      _errorMessage = error.message;
    } else if (error is ApiException) {
      _isForbidden = error.isForbidden;
      _errorMessage = error.message;
    } else {
      _isForbidden = false;
      _errorMessage = error.toString();
    }
    notifyListeners();
  }

  @protected
  Future<T?> runSafe<T>(
    Future<T> Function() action, {
    bool setLoadingFlag = true,
  }) async {
    if (setLoadingFlag) {
      _isLoading = true;
    }
    _errorMessage = null;
    _isForbidden = false;
    notifyListeners();
    try {
      final result = await action();
      return result;
    } catch (e) {
      setError(e);
      return null;
    } finally {
      if (setLoadingFlag) {
        _isLoading = false;
      }
      notifyListeners();
    }
  }
}
