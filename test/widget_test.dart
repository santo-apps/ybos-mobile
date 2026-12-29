import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ybos_mobile/core/network/api_client.dart';
import 'package:ybos_mobile/core/storage/secure_storage.dart';
import 'package:ybos_mobile/main.dart';

class _MemStorage implements KeyValueStorage {
  final Map<String, String> _m = {};
  @override
  Future<void> delete(String key) async => _m.remove(key);
  @override
  Future<void> deleteAll() async => _m.clear();
  @override
  Future<String?> read(String key) async => _m[key];
  @override
  Future<void> write(String key, String value) async => _m[key] = value;
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('Unauthenticated app bootstraps and renders LoginScreen',
      (tester) async {
    final mockHttp = MockClient((req) async {
      if (req.url.path == '/api/org/profile') {
        return http.Response(
          jsonEncode({'name': 'Yaandu OS', 'tagline': 'Business OS'}),
          200,
        );
      }
      return http.Response(jsonEncode({}), 200);
    });

    await tester.pumpWidget(
      YbosApp(
        apiClient: ApiClient(httpClient: mockHttp),
        storageService: SecureStorageService(storage: _MemStorage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Yaandu OS'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
  });

  testWidgets('Employee login renders ONLY HR, Projects, AI Copilot and self-service HR tabs',
      (tester) async {
    final storage = _MemStorage();
    await storage.write('ybos_auth_token', 'emp-token');
    await storage.write(
      'ybos_cached_user',
      jsonEncode({
        'id': 'e1',
        'name': 'Regular Staff',
        'email': 'staff@yaandu.test',
        'role': 'Employee',
      }),
    );

    final mockHttp = MockClient((req) async {
      if (req.url.path == '/api/auth/me') {
        return http.Response(
          jsonEncode({
            'id': 'e1',
            'name': 'Regular Staff',
            'email': 'staff@yaandu.test',
            'role': 'Employee',
          }),
          200,
        );
      }
      if (req.url.path == '/api/org/profile') {
        return http.Response(jsonEncode({'name': 'YBOS'}), 200);
      }
      return http.Response(jsonEncode([]), 200);
    });

    await tester.pumpWidget(
      YbosApp(
        apiClient: ApiClient(httpClient: mockHttp),
        storageService: SecureStorageService(storage: storage),
      ),
    );
    await tester.pumpAndSettle();

    // Bottom nav has ONLY HR, Projects, AI Copilot (NO Overview, NO Finance, NO Settings)
    expect(find.text('HR'), findsWidgets);
    expect(find.text('Projects'), findsOneWidget);
    expect(find.text('AI Copilot'), findsOneWidget);
    expect(find.text('Overview'), findsNothing);
    expect(find.text('Finance'), findsNothing);
    expect(find.text('Settings'), findsNothing);

    // HR tabs show self-service tabs and hide Employees / Departments / Payroll
    expect(find.text('Attendance & Shifts'), findsOneWidget);
    expect(find.text('Leaves'), findsOneWidget);
    expect(find.text('Employees'), findsNothing);
    expect(find.text('Payroll'), findsNothing);
  });

  testWidgets('HR Manager sees Stage 1 HR Approve and NOT Stage 2 Finance Settle',
      (tester) async {
    final storage = _MemStorage();
    await storage.write('ybos_auth_token', 'hr-token');
    await storage.write(
      'ybos_cached_user',
      jsonEncode({
        'id': 'hr1',
        'name': 'HR Lead',
        'email': 'hr@yaandu.test',
        'role': 'HR Manager',
      }),
    );

    final mockHttp = MockClient((req) async {
      if (req.url.path == '/api/auth/me') {
        return http.Response(
          jsonEncode({
            'id': 'hr1',
            'name': 'HR Lead',
            'email': 'hr@yaandu.test',
            'role': 'HR Manager',
          }),
          200,
        );
      }
      if (req.url.path == '/api/reimbursements') {
        return http.Response(
          jsonEncode([
            {
              'id': 'c1',
              'amount': 120,
              'category': 'Travel',
              'merchant': 'Metro Rail',
              'status': 'pending_hr',
            },
            {
              'id': 'c2',
              'amount': 250,
              'category': 'Software',
              'merchant': 'Cloud Host',
              'status': 'hr_approved',
            },
          ]),
          200,
        );
      }
      return http.Response(jsonEncode([]), 200);
    });

    await tester.pumpWidget(
      YbosApp(
        apiClient: ApiClient(httpClient: mockHttp),
        storageService: SecureStorageService(storage: storage),
      ),
    );
    await tester.pumpAndSettle();

    // Navigate to HR module
    await tester.tap(find.text('HR').first);
    await tester.pumpAndSettle();

    // Scroll HR chip bar to Reimbursements, ensure visible inside viewport, and tap it
    await tester.dragUntilVisible(
      find.text('Reimbursements'),
      find.byType(ListView).first,
      const Offset(-250, 0),
    );
    await tester.ensureVisible(find.text('Reimbursements'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reimbursements'));
    await tester.pumpAndSettle();

    expect(find.text('HR Approve (Stage 1)'), findsOneWidget);
    expect(find.text('Finance Settle (Stage 2)'), findsNothing);
    expect(find.text('Finance'), findsNothing);
  });

  testWidgets('Finance Officer sees Finance module and Stage 2 Finance Settle on HR-approved claims',
      (tester) async {
    final storage = _MemStorage();
    await storage.write('ybos_auth_token', 'fin-token');
    await storage.write(
      'ybos_cached_user',
      jsonEncode({
        'id': 'fin1',
        'name': 'Finance Officer User',
        'email': 'finance@yaandu.test',
        'role': 'Finance Officer',
      }),
    );

    final mockHttp = MockClient((req) async {
      if (req.url.path == '/api/auth/me') {
        return http.Response(
          jsonEncode({
            'id': 'fin1',
            'name': 'Finance Officer User',
            'email': 'finance@yaandu.test',
            'role': 'Finance Officer',
          }),
          200,
        );
      }
      if (req.url.path == '/api/reimbursements') {
        return http.Response(
          jsonEncode([
            {
              'id': 'c1',
              'amount': 120,
              'category': 'Travel',
              'merchant': 'Metro Rail',
              'status': 'pending_hr',
            },
            {
              'id': 'c2',
              'amount': 250,
              'category': 'Software',
              'merchant': 'Cloud Host',
              'status': 'hr_approved',
            },
          ]),
          200,
        );
      }
      return http.Response(jsonEncode([]), 200);
    });

    await tester.pumpWidget(
      YbosApp(
        apiClient: ApiClient(httpClient: mockHttp),
        storageService: SecureStorageService(storage: storage),
      ),
    );
    await tester.pumpAndSettle();

    // Navigate to Finance module
    await tester.tap(find.text('Finance').first);
    await tester.pumpAndSettle();

    // Switch to Reimbursement Settlement tab
    await tester.dragUntilVisible(
      find.text('Reimbursement Settlement'),
      find.byType(ListView).first,
      const Offset(-250, 0),
    );
    await tester.ensureVisible(find.text('Reimbursement Settlement'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reimbursement Settlement'));
    await tester.pumpAndSettle();

    // Scroll down the reimbursements ListView so the 2nd (hr_approved) claim card is built
    await tester.dragUntilVisible(
      find.text('Finance Settle (Stage 2)'),
      find.byType(ListView).last,
      const Offset(0, -250),
    );
    await tester.pumpAndSettle();

    expect(find.text('Finance Settle (Stage 2)'), findsOneWidget);
    expect(find.text('HR Approve (Stage 1)'), findsNothing);
  });
}
