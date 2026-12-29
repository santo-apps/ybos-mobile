import '../core/network/api_client.dart';
import '../models/reimbursement_model.dart';
import 'base_provider.dart';

enum ReimbursementSortField {
  dateNewest,
  dateOldest,
  amountHighToLow,
  amountLowToHigh,
  merchantAsc,
}

class ReimbursementProvider extends BaseDomainProvider {
  ReimbursementProvider(super.apiClient);

  List<ReimbursementModel> _claims = const [];
  final Map<String, Map<String, dynamic>> _proofCache = {};

  List<ReimbursementModel> get claims => _claims;

  // --- Computed Summary Metrics ---
  double get totalClaimedAmount =>
      _claims.fold<double>(0, (s, c) => s + c.amount);
  double get pendingHrAmount => _claims
      .where((c) => c.isPendingHr)
      .fold<double>(0, (s, c) => s + c.amount);
  double get awaitingFinanceAmount => _claims
      .where((c) => c.isHrApproved)
      .fold<double>(0, (s, c) => s + c.amount);
  double get settledAmount => _claims
      .where((c) => c.isSettled)
      .fold<double>(0, (s, c) => s + c.amount);

  int get pendingHrCount => _claims.where((c) => c.isPendingHr).length;
  int get awaitingFinanceCount => _claims.where((c) => c.isHrApproved).length;
  int get settledCount => _claims.where((c) => c.isSettled).length;
  int get rejectedCount => _claims.where((c) => c.isRejected).length;

  List<String> get uniqueCategories {
    final set = <String>{};
    for (final c in _claims) {
      if (c.category.trim().isNotEmpty) set.add(c.category.trim());
    }
    final list = set.toList()..sort();
    return list;
  }

  List<ReimbursementModel> filterAndSortClaims({
    String query = '',
    String stageFilter = 'all', // all | pending_hr | hr_approved | settled | rejected
    String? categoryFilter,
    ReimbursementSortField sortBy = ReimbursementSortField.dateNewest,
  }) {
    final q = query.trim().toLowerCase();
    final filtered = _claims.where((c) {
      if (stageFilter == 'pending_hr' && !c.isPendingHr) return false;
      if (stageFilter == 'hr_approved' && !c.isHrApproved) return false;
      if (stageFilter == 'settled' && !c.isSettled) return false;
      if (stageFilter == 'rejected' && !c.isRejected) return false;

      if (categoryFilter != null &&
          categoryFilter.isNotEmpty &&
          c.category.toLowerCase() != categoryFilter.toLowerCase()) {
        return false;
      }
      if (q.isNotEmpty) {
        final haystack = [
          c.merchant,
          c.category,
          c.employeeName,
          c.description,
          c.expenseDate,
          c.stageLabel,
        ].join(' ').toLowerCase();
        if (!haystack.contains(q)) return false;
      }
      return true;
    }).toList();

    filtered.sort((a, b) {
      return switch (sortBy) {
        ReimbursementSortField.dateNewest =>
          b.expenseDate.compareTo(a.expenseDate),
        ReimbursementSortField.dateOldest =>
          a.expenseDate.compareTo(b.expenseDate),
        ReimbursementSortField.amountHighToLow =>
          b.amount.compareTo(a.amount),
        ReimbursementSortField.amountLowToHigh =>
          a.amount.compareTo(b.amount),
        ReimbursementSortField.merchantAsc =>
          a.merchant.toLowerCase().compareTo(b.merchant.toLowerCase()),
      };
    });
    return filtered;
  }

  @override
  void resetState() {
    _claims = const [];
    _proofCache.clear();
  }

  Future<void> fetchClaims() async {
    await runSafe(() async {
      final res = await apiClient.get('/api/reimbursements');
      _claims = ApiClient.extractList(res, preferredKeys: ['reimbursements', 'claims'])
          .map(ReimbursementModel.fromJson)
          .toList();
    });
  }

  Future<bool> submitClaim({
    required double amount,
    required String category,
    required String merchant,
    String? description,
    String? expenseDate,
    required String proofBase64,
    required String proofFileName,
    required String proofMimeType,
  }) async {
    if (amount <= 0) {
      setError(ApiException(message: 'Amount must be greater than zero.'));
      return false;
    }
    if (proofBase64.isEmpty || proofFileName.isEmpty) {
      setError(ApiException(message: 'Receipt proof upload is required.'));
      return false;
    }
    final dataUrl = proofBase64.startsWith('data:')
        ? proofBase64
        : 'data:$proofMimeType;base64,$proofBase64';

    final result = await runSafe(() async {
      await apiClient.post(
        '/api/reimbursements',
        body: {
          'amount': amount,
          'category': category.trim(),
          'merchant': merchant.trim(),
          if (description != null && description.trim().isNotEmpty)
            'description': description.trim(),
          if (expenseDate != null && expenseDate.trim().isNotEmpty)
            'expenseDate': expenseDate.trim(),
          'proofDataUrl': dataUrl,
          'proofBase64': proofBase64,
          'proofFileName': proofFileName,
          'proofMimeType': proofMimeType,
        },
      );
      await fetchClaims();
      return true;
    });
    return result ?? false;
  }

  Future<Map<String, dynamic>?> fetchProof(String id) async {
    if (_proofCache.containsKey(id)) return _proofCache[id];
    final result = await runSafe(() async {
      final res = await apiClient.get('/api/reimbursements/$id/proof');
      final map = ApiClient.extractMap(res, preferredKeys: ['proof']);
      _proofCache[id] = map;
      return map;
    });
    return result;
  }

  /// Stage 1: HR Approve (Top Management OR pure HR roles)
  Future<bool> hrApprove(String id, {String? remarks}) async {
    if (auth?.canApproveReimbursementHr != true) {
      setError(ForbiddenException(
        message: 'Access Restricted: Only HR or Top Management can perform Stage 1 approval.',
      ));
      return false;
    }
    final result = await runSafe(() async {
      await apiClient.put(
        '/api/reimbursements/$id/hr-approve',
        body: {if (remarks != null && remarks.isNotEmpty) 'remarks': remarks},
      );
      await fetchClaims();
      return true;
    });
    return result ?? false;
  }

  /// Stage 1: HR Reject (Top Management OR pure HR roles)
  Future<bool> hrReject(String id, {required String reason}) async {
    if (auth?.canApproveReimbursementHr != true) {
      setError(ForbiddenException(
        message: 'Access Restricted: Only HR or Top Management can perform Stage 1 rejection.',
      ));
      return false;
    }
    final result = await runSafe(() async {
      await apiClient.put(
        '/api/reimbursements/$id/hr-reject',
        body: {'reason': reason.trim()},
      );
      await fetchClaims();
      return true;
    });
    return result ?? false;
  }

  /// Stage 2: Finance Settle (Top Management OR pure Accounting roles ONLY; HR-only CANNOT settle)
  Future<bool> financeSettle(String id, {String? paymentRef}) async {
    if (auth?.canSettleReimbursementFinance != true) {
      setError(ForbiddenException(
        message: 'Access Restricted: Only Finance/Accounting or Top Management can settle reimbursements.',
      ));
      return false;
    }
    final result = await runSafe(() async {
      await apiClient.put(
        '/api/reimbursements/$id/settle',
        body: {
          if (paymentRef != null && paymentRef.trim().isNotEmpty)
            'paymentReference': paymentRef.trim(),
        },
      );
      await fetchClaims();
      return true;
    });
    return result ?? false;
  }

  /// Stage 2: Finance Reject (Top Management OR pure Accounting roles ONLY)
  Future<bool> financeReject(String id, {required String reason}) async {
    if (auth?.canSettleReimbursementFinance != true) {
      setError(ForbiddenException(
        message: 'Access Restricted: Only Finance/Accounting or Top Management can reject at Stage 2.',
      ));
      return false;
    }
    final result = await runSafe(() async {
      await apiClient.put(
        '/api/reimbursements/$id/finance-reject',
        body: {'reason': reason.trim()},
      );
      await fetchClaims();
      return true;
    });
    return result ?? false;
  }

  Future<bool> deleteClaim(String id) async {
    final result = await runSafe(() async {
      await apiClient.delete('/api/reimbursements/$id');
      await fetchClaims();
      return true;
    });
    return result ?? false;
  }
}
