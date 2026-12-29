import '../core/network/api_client.dart';
import '../models/crm_models.dart';
import 'base_provider.dart';

enum LeadSortField {
  valueHighToLow,
  valueLowToHigh,
  nameAsc,
  companyAsc,
  stageAsc,
}

enum SalesQuoteSortField {
  totalHighToLow,
  totalLowToHigh,
  validUntilSoonest,
  customerAsc,
}

enum SalesOrderSortField {
  dateNewest,
  dateOldest,
  totalHighToLow,
  totalLowToHigh,
  customerAsc,
}

class CrmSalesProvider extends BaseDomainProvider {
  CrmSalesProvider(super.apiClient);

  List<LeadModel> _leads = const [];
  Map<String, dynamic> _customersSummary = const {};
  Map<String, dynamic> _vendorsSummary = const {};
  List<Map<String, dynamic>> _products = const [];
  List<Map<String, dynamic>> _services = const [];
  List<SalesQuotationModel> _quotations = const [];
  List<SalesOrderModel> _orders = const [];
  List<Map<String, dynamic>> _collections = const [];
  List<Map<String, dynamic>> _targets = const [];
  List<Map<String, dynamic>> _subscriptions = const [];
  List<Map<String, dynamic>> _commissions = const [];

  List<LeadModel> get leads => _leads;
  Map<String, dynamic> get customersSummary => _customersSummary;
  Map<String, dynamic> get vendorsSummary => _vendorsSummary;
  List<Map<String, dynamic>> get products => _products;
  List<Map<String, dynamic>> get services => _services;
  List<SalesQuotationModel> get quotations => _quotations;
  List<SalesOrderModel> get orders => _orders;
  List<Map<String, dynamic>> get collections => _collections;
  List<Map<String, dynamic>> get targets => _targets;
  List<Map<String, dynamic>> get subscriptions => _subscriptions;
  List<Map<String, dynamic>> get commissions => _commissions;

  // --- Computed Live CRM & Sales Summaries (real API data only) ---
  double get totalPipelineValue =>
      _leads.fold<double>(0, (s, l) => s + l.value);

  int get wonLeadsCount => _leads
      .where((l) => l.stage.toLowerCase().contains('won'))
      .length;

  double get wonPipelineValue => _leads
      .where((l) => l.stage.toLowerCase().contains('won'))
      .fold<double>(0, (s, l) => s + l.value);

  int get lostLeadsCount => _leads
      .where((l) => l.stage.toLowerCase().contains('lost'))
      .length;

  double get winRate =>
      _leads.isEmpty ? 0.0 : (wonLeadsCount / _leads.length).clamp(0.0, 1.0);

  double get totalQuotationsValue =>
      _quotations.fold<double>(0, (s, q) => s + q.total);

  double get totalOrdersValue =>
      _orders.fold<double>(0, (s, o) => s + o.total);

  int get openQuotationsCount => _quotations
      .where((q) {
        final s = q.status.toLowerCase();
        return !s.contains('convert') && !s.contains('reject') && !s.contains('expir');
      })
      .length;

  List<String> get uniqueLeadStages {
    final set = <String>{};
    for (final l in _leads) {
      if (l.stage.trim().isNotEmpty) set.add(l.stage.trim());
    }
    return set.toList()..sort();
  }

  List<String> get uniqueLeadSources {
    final set = <String>{};
    for (final l in _leads) {
      if (l.source.trim().isNotEmpty) set.add(l.source.trim());
    }
    return set.toList()..sort();
  }

  List<String> get uniqueQuotationStatuses {
    final set = <String>{};
    for (final q in _quotations) {
      if (q.status.trim().isNotEmpty) set.add(q.status.trim());
    }
    return set.toList()..sort();
  }

  List<String> get uniqueOrderStatuses {
    final set = <String>{};
    for (final o in _orders) {
      if (o.status.trim().isNotEmpty) set.add(o.status.trim());
    }
    return set.toList()..sort();
  }

  // --- Search, Filter & Sort Engines ---
  List<LeadModel> filterAndSortLeads({
    String query = '',
    String? stageFilter,
    String? sourceFilter,
    LeadSortField sortBy = LeadSortField.valueHighToLow,
  }) {
    final q = query.trim().toLowerCase();
    final filtered = _leads.where((lead) {
      if (stageFilter != null &&
          stageFilter.isNotEmpty &&
          lead.stage.toLowerCase() != stageFilter.toLowerCase()) {
        return false;
      }
      if (sourceFilter != null &&
          sourceFilter.isNotEmpty &&
          lead.source.toLowerCase() != sourceFilter.toLowerCase()) {
        return false;
      }
      if (q.isNotEmpty) {
        final haystack = [
          lead.name,
          lead.company,
          lead.email,
          lead.phone,
          lead.stage,
          lead.source,
          lead.ownerName,
        ].join(' ').toLowerCase();
        if (!haystack.contains(q)) return false;
      }
      return true;
    }).toList();

    filtered.sort((a, b) {
      return switch (sortBy) {
        LeadSortField.valueHighToLow => b.value.compareTo(a.value),
        LeadSortField.valueLowToHigh => a.value.compareTo(b.value),
        LeadSortField.nameAsc =>
          a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        LeadSortField.companyAsc =>
          a.company.toLowerCase().compareTo(b.company.toLowerCase()),
        LeadSortField.stageAsc =>
          a.stage.toLowerCase().compareTo(b.stage.toLowerCase()),
      };
    });
    return filtered;
  }

  List<SalesQuotationModel> filterAndSortQuotations({
    String query = '',
    String? statusFilter,
    SalesQuoteSortField sortBy = SalesQuoteSortField.totalHighToLow,
  }) {
    final q = query.trim().toLowerCase();
    final filtered = _quotations.where((quote) {
      if (statusFilter != null &&
          statusFilter.isNotEmpty &&
          quote.status.toLowerCase() != statusFilter.toLowerCase()) {
        return false;
      }
      if (q.isNotEmpty) {
        final haystack = [
          quote.quoteNumber,
          quote.customerName,
          quote.status,
          quote.validUntil,
        ].join(' ').toLowerCase();
        if (!haystack.contains(q)) return false;
      }
      return true;
    }).toList();

    filtered.sort((a, b) {
      return switch (sortBy) {
        SalesQuoteSortField.totalHighToLow => b.total.compareTo(a.total),
        SalesQuoteSortField.totalLowToHigh => a.total.compareTo(b.total),
        SalesQuoteSortField.validUntilSoonest =>
          a.validUntil.compareTo(b.validUntil),
        SalesQuoteSortField.customerAsc =>
          a.customerName.toLowerCase().compareTo(b.customerName.toLowerCase()),
      };
    });
    return filtered;
  }

  List<SalesOrderModel> filterAndSortOrders({
    String query = '',
    String? statusFilter,
    SalesOrderSortField sortBy = SalesOrderSortField.dateNewest,
  }) {
    final q = query.trim().toLowerCase();
    final filtered = _orders.where((order) {
      if (statusFilter != null &&
          statusFilter.isNotEmpty &&
          order.status.toLowerCase() != statusFilter.toLowerCase()) {
        return false;
      }
      if (q.isNotEmpty) {
        final haystack = [
          order.orderNumber,
          order.customerName,
          order.status,
          order.orderDate,
        ].join(' ').toLowerCase();
        if (!haystack.contains(q)) return false;
      }
      return true;
    }).toList();

    filtered.sort((a, b) {
      return switch (sortBy) {
        SalesOrderSortField.dateNewest => b.orderDate.compareTo(a.orderDate),
        SalesOrderSortField.dateOldest => a.orderDate.compareTo(b.orderDate),
        SalesOrderSortField.totalHighToLow => b.total.compareTo(a.total),
        SalesOrderSortField.totalLowToHigh => a.total.compareTo(b.total),
        SalesOrderSortField.customerAsc =>
          a.customerName.toLowerCase().compareTo(b.customerName.toLowerCase()),
      };
    });
    return filtered;
  }

  @override
  void resetState() {
    _leads = const [];
    _customersSummary = const {};
    _vendorsSummary = const {};
    _products = const [];
    _services = const [];
    _quotations = const [];
    _orders = const [];
    _collections = const [];
    _targets = const [];
    _subscriptions = const [];
    _commissions = const [];
  }

  Future<void> fetchLeads() async {
    await runSafe(() async {
      final res = await apiClient.get('/api/crm/leads');
      _leads = ApiClient.extractList(res, preferredKeys: ['leads'])
          .map(LeadModel.fromJson)
          .toList();
    });
  }

  Future<bool> createLead(Map<String, dynamic> payload) async {
    final res = await runSafe(() async {
      await apiClient.post('/api/crm/leads', body: payload);
      await fetchLeads();
      return true;
    });
    return res ?? false;
  }

  Future<bool> updateLead(String id, Map<String, dynamic> payload) async {
    final res = await runSafe(() async {
      await apiClient.put('/api/crm/leads/$id', body: payload);
      await fetchLeads();
      return true;
    });
    return res ?? false;
  }

  Future<void> fetchCustomersSummary() async {
    await runSafe(() async {
      final res = await apiClient.get('/api/customers/summary');
      _customersSummary = ApiClient.extractMap(res);
    });
  }

  Future<void> fetchVendorsSummary() async {
    await runSafe(() async {
      final res = await apiClient.get('/api/vendors/summary');
      _vendorsSummary = ApiClient.extractMap(res);
    });
  }

  Future<void> fetchSalesAll() async {
    await runSafe(() async {
      final results = await Future.wait([
        apiClient.get('/api/sales/products').catchError((_) => null),
        apiClient.get('/api/sales/services').catchError((_) => null),
        apiClient.get('/api/sales/quotations').catchError((_) => null),
        apiClient.get('/api/sales/orders').catchError((_) => null),
        apiClient.get('/api/sales/collections').catchError((_) => null),
        apiClient.get('/api/sales/targets').catchError((_) => null),
        apiClient.get('/api/sales/subscriptions').catchError((_) => null),
        apiClient.get('/api/sales/commissions').catchError((_) => null),
      ]);
      _products = ApiClient.extractList(results[0], preferredKeys: ['products']);
      _services = ApiClient.extractList(results[1], preferredKeys: ['services']);
      _quotations =
          ApiClient.extractList(results[2], preferredKeys: ['quotations'])
              .map(SalesQuotationModel.fromJson)
              .toList();
      _orders = ApiClient.extractList(results[3], preferredKeys: ['orders'])
          .map(SalesOrderModel.fromJson)
          .toList();
      _collections =
          ApiClient.extractList(results[4], preferredKeys: ['collections']);
      _targets = ApiClient.extractList(results[5], preferredKeys: ['targets']);
      _subscriptions =
          ApiClient.extractList(results[6], preferredKeys: ['subscriptions']);
      _commissions =
          ApiClient.extractList(results[7], preferredKeys: ['commissions']);
    });
  }

  Future<bool> convertQuotationToOrder(String id) async {
    final res = await runSafe(() async {
      await apiClient.post('/api/sales/quotations/$id/convert-to-order');
      await fetchSalesAll();
      return true;
    });
    return res ?? false;
  }

  Future<bool> createInvoiceFromOrder(String id) async {
    final res = await runSafe(() async {
      await apiClient.post('/api/sales/orders/$id/create-invoice');
      await fetchSalesAll();
      return true;
    });
    return res ?? false;
  }

  Future<bool> createProjectFromOrder(String id) async {
    final res = await runSafe(() async {
      await apiClient.post('/api/sales/orders/$id/create-project');
      await fetchSalesAll();
      return true;
    });
    return res ?? false;
  }

  Future<bool> sendCollectionReminder(String id) async {
    final res = await runSafe(() async {
      await apiClient.post('/api/sales/collections/$id/send-reminder');
      return true;
    });
    return res ?? false;
  }

  Future<bool> approveCommission(String id) async {
    final res = await runSafe(() async {
      await apiClient.put('/api/sales/commissions/$id/approve');
      await fetchSalesAll();
      return true;
    });
    return res ?? false;
  }
}
