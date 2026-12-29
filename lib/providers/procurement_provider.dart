import '../core/network/api_client.dart';
import '../models/procurement_models.dart';
import '../models/vendor_model.dart';
import 'base_provider.dart';

enum VendorSortField {
  nameAsc,
  nameDesc,
  ratingHighToLow,
  categoryAsc,
}

enum PrSortField {
  amountHighToLow,
  amountLowToHigh,
  dateNewest,
  statusAsc,
}

enum PoSortField {
  dateNewest,
  dateOldest,
  totalHighToLow,
  totalLowToHigh,
  vendorAsc,
}

/// Manages Procurement workflows and the centralized Vendors directory
/// (`GET /api/procurement/vendors`) used as the single source of truth across
/// Procurement, Finance, and Assets.
class ProcurementProvider extends BaseDomainProvider {
  ProcurementProvider(super.apiClient);

  List<VendorModel> _vendors = const [];
  List<Map<String, dynamic>> _vendorEvaluations = const [];
  List<PurchaseRequisitionModel> _prs = const [];
  List<RfqModel> _rfqs = const [];
  List<VendorQuotationModel> _quotations = const [];
  List<PurchaseOrderModel> _pos = const [];
  List<GrnModel> _grns = const [];
  List<Map<String, dynamic>> _bills = const [];
  Map<String, dynamic> _reports = const {};

  List<VendorModel> get vendors => _vendors;
  List<Map<String, dynamic>> get vendorEvaluations => _vendorEvaluations;
  List<PurchaseRequisitionModel> get prs => _prs;
  List<RfqModel> get rfqs => _rfqs;
  List<VendorQuotationModel> get quotations => _quotations;
  List<PurchaseOrderModel> get pos => _pos;
  List<GrnModel> get grns => _grns;
  List<Map<String, dynamic>> get bills => _bills;
  Map<String, dynamic> get reports => _reports;

  // --- Computed Live Summaries (strictly from real API records) ---
  int get activeVendorsCount => _vendors
      .where((v) =>
          !v.status.toLowerCase().contains('inactive') &&
          !v.status.toLowerCase().contains('block'))
      .length;

  double get averageVendorRating {
    final rated = _vendors.where((v) => v.rating > 0).toList();
    if (rated.isEmpty) return 0.0;
    return rated.fold<double>(0, (s, v) => s + v.rating) / rated.length;
  }

  double get totalPrEstimatedValue =>
      _prs.fold<double>(0, (s, p) => s + p.estimatedAmount);

  int get pendingPrsCount =>
      _prs.where((p) => p.status.toLowerCase().contains('pending')).length;

  double get totalPoSpendValue =>
      _pos.fold<double>(0, (s, p) => s + p.total);

  int get receivedPosCount =>
      _pos.where((p) => p.status.toLowerCase().contains('receiv')).length;

  int get openPosCount => _pos.length - receivedPosCount;

  double get totalQuotationsValue =>
      _quotations.fold<double>(0, (s, q) => s + q.total);

  int get awardedQuotationsCount =>
      _quotations.where((q) => q.status.toLowerCase().contains('award')).length;

  int get unpaidBillsCount => _bills
      .where((b) => (b['status'] ?? '').toString().toLowerCase() != 'paid')
      .length;

  List<String> get uniqueVendorCategories {
    final set = <String>{};
    for (final v in _vendors) {
      if (v.category.trim().isNotEmpty) set.add(v.category.trim());
    }
    return set.toList()..sort();
  }

  List<String> get uniqueVendorStatuses {
    final set = <String>{};
    for (final v in _vendors) {
      if (v.status.trim().isNotEmpty) set.add(v.status.trim());
    }
    return set.toList()..sort();
  }

  List<String> get uniquePrStatuses {
    final set = <String>{};
    for (final p in _prs) {
      if (p.status.trim().isNotEmpty) set.add(p.status.trim());
    }
    return set.toList()..sort();
  }

  List<String> get uniquePoStatuses {
    final set = <String>{};
    for (final p in _pos) {
      if (p.status.trim().isNotEmpty) set.add(p.status.trim());
    }
    return set.toList()..sort();
  }

  // --- Search, Filter & Sort Engines ---
  List<VendorModel> filterAndSortVendors({
    String query = '',
    String? categoryFilter,
    String? statusFilter,
    VendorSortField sortBy = VendorSortField.nameAsc,
  }) {
    final q = query.trim().toLowerCase();
    final filtered = _vendors.where((v) {
      if (categoryFilter != null &&
          categoryFilter.isNotEmpty &&
          v.category.toLowerCase() != categoryFilter.toLowerCase()) {
        return false;
      }
      if (statusFilter != null &&
          statusFilter.isNotEmpty &&
          v.status.toLowerCase() != statusFilter.toLowerCase()) {
        return false;
      }
      if (q.isNotEmpty) {
        final haystack = [
          v.name,
          v.code,
          v.category,
          v.contactName,
          v.email,
          v.phone,
          v.status,
          v.address,
        ].join(' ').toLowerCase();
        if (!haystack.contains(q)) return false;
      }
      return true;
    }).toList();

    filtered.sort((a, b) {
      return switch (sortBy) {
        VendorSortField.nameAsc =>
          a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        VendorSortField.nameDesc =>
          b.name.toLowerCase().compareTo(a.name.toLowerCase()),
        VendorSortField.ratingHighToLow => b.rating.compareTo(a.rating),
        VendorSortField.categoryAsc =>
          a.category.toLowerCase().compareTo(b.category.toLowerCase()),
      };
    });
    return filtered;
  }

  List<PurchaseRequisitionModel> filterAndSortPrs({
    String query = '',
    String? statusFilter,
    PrSortField sortBy = PrSortField.dateNewest,
  }) {
    final q = query.trim().toLowerCase();
    final filtered = _prs.where((pr) {
      if (statusFilter != null &&
          statusFilter.isNotEmpty &&
          pr.status.toLowerCase() != statusFilter.toLowerCase()) {
        return false;
      }
      if (q.isNotEmpty) {
        final haystack = [
          pr.prNumber,
          pr.title,
          pr.department,
          pr.requesterName,
          pr.status,
        ].join(' ').toLowerCase();
        if (!haystack.contains(q)) return false;
      }
      return true;
    }).toList();

    filtered.sort((a, b) {
      return switch (sortBy) {
        PrSortField.amountHighToLow =>
          b.estimatedAmount.compareTo(a.estimatedAmount),
        PrSortField.amountLowToHigh =>
          a.estimatedAmount.compareTo(b.estimatedAmount),
        PrSortField.dateNewest => b.createdAt.compareTo(a.createdAt),
        PrSortField.statusAsc =>
          a.status.toLowerCase().compareTo(b.status.toLowerCase()),
      };
    });
    return filtered;
  }

  List<PurchaseOrderModel> filterAndSortPos({
    String query = '',
    String? statusFilter,
    PoSortField sortBy = PoSortField.dateNewest,
  }) {
    final q = query.trim().toLowerCase();
    final filtered = _pos.where((po) {
      if (statusFilter != null &&
          statusFilter.isNotEmpty &&
          po.status.toLowerCase() != statusFilter.toLowerCase()) {
        return false;
      }
      if (q.isNotEmpty) {
        final haystack = [
          po.poNumber,
          po.vendorName,
          po.status,
          po.orderDate,
        ].join(' ').toLowerCase();
        if (!haystack.contains(q)) return false;
      }
      return true;
    }).toList();

    filtered.sort((a, b) {
      return switch (sortBy) {
        PoSortField.dateNewest => b.orderDate.compareTo(a.orderDate),
        PoSortField.dateOldest => a.orderDate.compareTo(b.orderDate),
        PoSortField.totalHighToLow => b.total.compareTo(a.total),
        PoSortField.totalLowToHigh => a.total.compareTo(b.total),
        PoSortField.vendorAsc =>
          a.vendorName.toLowerCase().compareTo(b.vendorName.toLowerCase()),
      };
    });
    return filtered;
  }

  @override
  void resetState() {
    _vendors = const [];
    _vendorEvaluations = const [];
    _prs = const [];
    _rfqs = const [];
    _quotations = const [];
    _pos = const [];
    _grns = const [];
    _bills = const [];
    _reports = const {};
  }

  /// Centralized vendors single source of truth (`GET /api/procurement/vendors`).
  Future<void> fetchVendors() async {
    await runSafe(() async {
      final res = await apiClient.get('/api/procurement/vendors');
      _vendors = ApiClient.extractList(res, preferredKeys: ['vendors'])
          .map(VendorModel.fromJson)
          .toList();
    });
  }

  Future<bool> createVendor(Map<String, dynamic> payload) async {
    final res = await runSafe(() async {
      await apiClient.post('/api/procurement/vendors', body: payload);
      await fetchVendors();
      return true;
    });
    return res ?? false;
  }

  Future<bool> updateVendor(String id, Map<String, dynamic> payload) async {
    final res = await runSafe(() async {
      await apiClient.put('/api/procurement/vendors/$id', body: payload);
      await fetchVendors();
      return true;
    });
    return res ?? false;
  }

  Future<bool> deleteVendor(String id) async {
    final res = await runSafe(() async {
      await apiClient.delete('/api/procurement/vendors/$id');
      await fetchVendors();
      return true;
    });
    return res ?? false;
  }

  Future<void> fetchAllProcurement() async {
    await runSafe(() async {
      final results = await Future.wait([
        apiClient.get('/api/procurement/vendors').catchError((_) => null),
        apiClient.get('/api/procurement/prs').catchError((_) => null),
        apiClient.get('/api/procurement/rfqs').catchError((_) => null),
        apiClient.get('/api/procurement/quotations').catchError((_) => null),
        apiClient.get('/api/procurement/pos').catchError((_) => null),
        apiClient.get('/api/procurement/grns').catchError((_) => null),
        apiClient.get('/api/procurement/bills').catchError((_) => null),
        apiClient
            .get('/api/procurement/vendor-evaluations')
            .catchError((_) => null),
      ]);
      _vendors = ApiClient.extractList(results[0], preferredKeys: ['vendors'])
          .map(VendorModel.fromJson)
          .toList();
      _prs = ApiClient.extractList(results[1], preferredKeys: ['prs'])
          .map(PurchaseRequisitionModel.fromJson)
          .toList();
      _rfqs = ApiClient.extractList(results[2], preferredKeys: ['rfqs'])
          .map(RfqModel.fromJson)
          .toList();
      _quotations =
          ApiClient.extractList(results[3], preferredKeys: ['quotations'])
              .map(VendorQuotationModel.fromJson)
              .toList();
      _pos = ApiClient.extractList(results[4], preferredKeys: ['pos', 'orders'])
          .map(PurchaseOrderModel.fromJson)
          .toList();
      _grns = ApiClient.extractList(results[5], preferredKeys: ['grns'])
          .map(GrnModel.fromJson)
          .toList();
      _bills = ApiClient.extractList(results[6], preferredKeys: ['bills']);
      _vendorEvaluations =
          ApiClient.extractList(results[7], preferredKeys: ['evaluations']);
    });
  }

  Future<bool> createPr(Map<String, dynamic> payload) async {
    final res = await runSafe(() async {
      await apiClient.post('/api/procurement/prs', body: payload);
      await fetchAllProcurement();
      return true;
    });
    return res ?? false;
  }

  Future<bool> approvePr(String id) async {
    final res = await runSafe(() async {
      await apiClient.post('/api/procurement/prs/$id/approve');
      await fetchAllProcurement();
      return true;
    });
    return res ?? false;
  }

  Future<bool> convertPrToRfq(String id) async {
    final res = await runSafe(() async {
      await apiClient.post('/api/procurement/prs/$id/convert-to-rfq');
      await fetchAllProcurement();
      return true;
    });
    return res ?? false;
  }

  Future<bool> awardQuotation(String id) async {
    final res = await runSafe(() async {
      await apiClient.post('/api/procurement/quotations/$id/award');
      await fetchAllProcurement();
      return true;
    });
    return res ?? false;
  }

  Future<bool> receivePo(String id) async {
    final res = await runSafe(() async {
      await apiClient.post('/api/procurement/pos/$id/receive');
      await fetchAllProcurement();
      return true;
    });
    return res ?? false;
  }

  Future<bool> payProcurementBill(String id) async {
    final res = await runSafe(() async {
      await apiClient.put('/api/procurement/bills/$id/pay');
      await fetchAllProcurement();
      return true;
    });
    return res ?? false;
  }

  Future<void> fetchReports() async {
    await runSafe(() async {
      final res = await apiClient.get('/api/procurement/reports');
      _reports = ApiClient.extractMap(res);
    });
  }
}
