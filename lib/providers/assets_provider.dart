import '../core/network/api_client.dart';
import '../models/asset_model.dart';
import '../models/vendor_model.dart';
import 'base_provider.dart';
import 'procurement_provider.dart';

enum AssetSortField {
  nameAsc,
  nameDesc,
  valueHighToLow,
  valueLowToHigh,
  purchaseDateNewest,
  purchaseDateOldest,
  statusAsc,
}

/// Manages Assets & Equipment.
/// Vendors are NOT duplicated locally here — they are sourced directly from
/// [ProcurementProvider] (`GET /api/procurement/vendors`).
class AssetsProvider extends BaseDomainProvider {
  AssetsProvider(super.apiClient);

  ProcurementProvider? _procurementProvider;

  List<AssetModel> _assets = const [];
  List<Map<String, dynamic>> _categories = const [];
  List<Map<String, dynamic>> _locations = const [];
  List<Map<String, dynamic>> _assignments = const [];
  List<Map<String, dynamic>> _maintenance = const [];
  List<Map<String, dynamic>> _warranties = const [];
  List<Map<String, dynamic>> _licenses = const [];
  List<Map<String, dynamic>> _depreciation = const [];
  List<Map<String, dynamic>> _history = const [];
  Map<String, dynamic> _reports = const {};

  List<AssetModel> get assets => _assets;
  List<Map<String, dynamic>> get categories => _categories;
  List<Map<String, dynamic>> get locations => _locations;
  List<Map<String, dynamic>> get assignments => _assignments;
  List<Map<String, dynamic>> get maintenance => _maintenance;
  List<Map<String, dynamic>> get warranties => _warranties;
  List<Map<String, dynamic>> get licenses => _licenses;
  List<Map<String, dynamic>> get depreciation => _depreciation;
  List<Map<String, dynamic>> get history => _history;
  Map<String, dynamic> get reports => _reports;

  /// Centralized vendor list from ProcurementProvider (single source of truth).
  List<VendorModel> get centralizedVendors =>
      _procurementProvider?.vendors ?? const [];

  // --- Computed Summary Metrics (strictly from real API records) ---
  int get totalAssetsCount => _assets.length;
  int get assignedAssetsCount => _assets.where((a) => a.isAssigned).length;
  int get availableAssetsCount => _assets.where((a) => a.isAvailable).length;
  int get inMaintenanceCount => _assets.where((a) => a.isInMaintenance).length;

  double get totalPurchaseValue =>
      _assets.fold<double>(0, (sum, a) => sum + a.purchaseValue);

  double get totalBookValue =>
      _assets.fold<double>(0, (sum, a) => sum + a.effectiveBookValue);

  double get totalDepreciationValue =>
      (totalPurchaseValue - totalBookValue).clamp(0.0, double.infinity);

  double get utilizationRate =>
      totalAssetsCount == 0 ? 0.0 : assignedAssetsCount / totalAssetsCount;

  List<String> get uniqueStatuses {
    final set = <String>{};
    for (final a in _assets) {
      if (a.status.trim().isNotEmpty) set.add(a.status.trim());
    }
    final list = set.toList()..sort();
    return list;
  }

  List<String> get uniqueCategories {
    final set = <String>{};
    for (final a in _assets) {
      if (a.category.trim().isNotEmpty) set.add(a.category.trim());
    }
    for (final c in _categories) {
      final name = (c['name'] ?? c['categoryName'] ?? '').toString().trim();
      if (name.isNotEmpty) set.add(name);
    }
    final list = set.toList()..sort();
    return list;
  }

  List<String> get uniqueLocations {
    final set = <String>{};
    for (final a in _assets) {
      if (a.location.trim().isNotEmpty) set.add(a.location.trim());
    }
    for (final l in _locations) {
      final name = (l['name'] ?? l['locationName'] ?? '').toString().trim();
      if (name.isNotEmpty) set.add(name);
    }
    final list = set.toList()..sort();
    return list;
  }

  /// Applies search, multi-facet filters, and sorting over live assets.
  List<AssetModel> filterAndSortAssets({
    String query = '',
    String? statusFilter,
    String? categoryFilter,
    String? locationFilter,
    AssetSortField sortBy = AssetSortField.nameAsc,
  }) {
    final q = query.trim().toLowerCase();
    final filtered = _assets.where((asset) {
      if (statusFilter != null &&
          statusFilter.isNotEmpty &&
          asset.status.toLowerCase() != statusFilter.toLowerCase()) {
        return false;
      }
      if (categoryFilter != null &&
          categoryFilter.isNotEmpty &&
          asset.category.toLowerCase() != categoryFilter.toLowerCase()) {
        return false;
      }
      if (locationFilter != null &&
          locationFilter.isNotEmpty &&
          asset.location.toLowerCase() != locationFilter.toLowerCase()) {
        return false;
      }
      if (q.isNotEmpty) {
        final haystack = [
          asset.name,
          asset.assetTag,
          asset.serialNumber,
          asset.category,
          asset.location,
          asset.custodianName,
          asset.vendorName,
          asset.manufacturer,
          asset.model,
          asset.department,
          asset.status,
        ].join(' ').toLowerCase();
        if (!haystack.contains(q)) return false;
      }
      return true;
    }).toList();

    filtered.sort((a, b) {
      return switch (sortBy) {
        AssetSortField.nameAsc =>
          a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        AssetSortField.nameDesc =>
          b.name.toLowerCase().compareTo(a.name.toLowerCase()),
        AssetSortField.valueHighToLow =>
          b.effectiveBookValue.compareTo(a.effectiveBookValue),
        AssetSortField.valueLowToHigh =>
          a.effectiveBookValue.compareTo(b.effectiveBookValue),
        AssetSortField.purchaseDateNewest =>
          b.purchaseDate.compareTo(a.purchaseDate),
        AssetSortField.purchaseDateOldest =>
          a.purchaseDate.compareTo(b.purchaseDate),
        AssetSortField.statusAsc =>
          a.status.toLowerCase().compareTo(b.status.toLowerCase()),
      };
    });

    return filtered;
  }

  void linkProcurement(ProcurementProvider procurement) {
    _procurementProvider = procurement;
  }

  @override
  void resetState() {
    _assets = const [];
    _categories = const [];
    _locations = const [];
    _assignments = const [];
    _maintenance = const [];
    _warranties = const [];
    _licenses = const [];
    _depreciation = const [];
    _history = const [];
    _reports = const {};
  }

  Future<void> fetchAllAssets() async {
    await runSafe(() async {
      // Refresh centralized vendors from ProcurementProvider
      if (_procurementProvider != null) {
        await _procurementProvider!.fetchVendors();
      }
      final results = await Future.wait([
        apiClient.get('/api/assets').catchError((_) => null),
        apiClient.get('/api/assets/list').catchError((_) => null),
        apiClient.get('/api/assets/categories').catchError((_) => null),
        apiClient.get('/api/assets/assignments').catchError((_) => null),
        apiClient.get('/api/assets/locations').catchError((_) => null),
        apiClient.get('/api/assets/maintenance').catchError((_) => null),
        apiClient.get('/api/assets/warranties').catchError((_) => null),
        apiClient.get('/api/assets/licenses').catchError((_) => null),
        apiClient.get('/api/assets/depreciation').catchError((_) => null),
        apiClient.get('/api/assets/history').catchError((_) => null),
        apiClient.get('/api/assets/reports').catchError((_) => null),
      ]);

      final primaryAssets =
          ApiClient.extractList(results[0], preferredKeys: ['assets']);
      final fallbackList =
          ApiClient.extractList(results[1], preferredKeys: ['assets', 'list']);
      _categories =
          ApiClient.extractList(results[2], preferredKeys: ['categories']);
      _assignments =
          ApiClient.extractList(results[3], preferredKeys: ['assignments']);
      _locations =
          ApiClient.extractList(results[4], preferredKeys: ['locations']);
      _maintenance =
          ApiClient.extractList(results[5], preferredKeys: ['maintenance']);
      _warranties =
          ApiClient.extractList(results[6], preferredKeys: ['warranties']);
      _licenses =
          ApiClient.extractList(results[7], preferredKeys: ['licenses']);
      _depreciation =
          ApiClient.extractList(results[8], preferredKeys: ['depreciation']);
      _history = ApiClient.extractList(results[9], preferredKeys: ['history']);
      _reports = ApiClient.extractMap(results[10]);

      final rawInventory = primaryAssets.isNotEmpty
          ? primaryAssets
          : (fallbackList.isNotEmpty ? fallbackList : _assignments);
      _assets = rawInventory.map(AssetModel.fromJson).toList();
    });
  }

  Future<bool> createAsset(Map<String, dynamic> payload) async {
    final res = await runSafe(() async {
      await apiClient.post('/api/assets', body: payload);
      await fetchAllAssets();
      return true;
    });
    return res ?? false;
  }

  Future<bool> createAssignment(Map<String, dynamic> payload) async {
    final res = await runSafe(() async {
      await apiClient.post('/api/assets/assignments', body: payload);
      await fetchAllAssets();
      return true;
    });
    return res ?? false;
  }

  Future<bool> transferAsset(Map<String, dynamic> payload) async {
    final res = await runSafe(() async {
      await apiClient.post('/api/assets/transfer', body: payload);
      await fetchAllAssets();
      return true;
    });
    return res ?? false;
  }

  Future<bool> returnAsset(Map<String, dynamic> payload) async {
    final res = await runSafe(() async {
      await apiClient.post('/api/assets/return', body: payload);
      await fetchAllAssets();
      return true;
    });
    return res ?? false;
  }

  Future<bool> createMaintenance(Map<String, dynamic> payload) async {
    final res = await runSafe(() async {
      await apiClient.post('/api/assets/maintenance', body: payload);
      await fetchAllAssets();
      return true;
    });
    return res ?? false;
  }

  Future<bool> createLicense(Map<String, dynamic> payload) async {
    final res = await runSafe(() async {
      await apiClient.post('/api/assets/licenses', body: payload);
      await fetchAllAssets();
      return true;
    });
    return res ?? false;
  }
}
