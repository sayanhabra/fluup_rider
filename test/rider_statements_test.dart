import 'package:adm_rider/core/api/api_service.dart';
import 'package:adm_rider/modules/dashboard/screens/profile_screen.dart';
import 'package:adm_rider/modules/profile/models/rider_statement_model.dart';
import 'package:adm_rider/modules/profile/providers/rider_statement_provider.dart';
import 'package:adm_rider/modules/profile/screens/rider_statements_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeStatementApiService extends ApiService {
  final List<int> requestedPages = [];
  Map<String, String>? generatedDates;
  int? downloadedStatementId;

  @override
  Future<RiderStatementsResponse> getRiderStatements({
    int page = 1,
    int limit = 20,
  }) async {
    requestedPages.add(page);
    if (page == 1) {
      return RiderStatementsResponse.fromJson({
        'statusCode': 200,
        'message': 'Statements retrieved successfully',
        'response': {
          'data': [
            {
              'id': 11,
              'statementNumber': 'STMT-20261101-RIDER-5-1234',
              'userRole': 'RIDER',
              'periodStart': '2026-11-01',
              'periodEnd': '2026-11-30',
              'totalOrdersCount': 42,
              'grossEarningsAmount': 350000,
              'totalWithdrawnAmount': 250000,
              'openingPayoutBalance': 10000,
              'closingPayoutBalance': 110000,
              'pdfUrl': 'https://api.fluup.online/uploads/statements/rider/5/stmt11.pdf',
              'createdAt': '2026-12-01T05:00:00.000Z',
            },
          ],
          'pagination': {'page': 1, 'limit': 1, 'total': 2},
        },
      });
    }

    return RiderStatementsResponse.fromJson({
      'statusCode': 200,
      'message': 'Statements retrieved successfully',
      'response': {
        'data': [
          {
            'id': 10,
            'statementNumber': 'STMT-20261001-RIDER-5-5678',
            'userRole': 'RIDER',
            'periodStart': '2026-10-01',
            'periodEnd': '2026-10-31',
            'totalOrdersCount': 28,
            'grossEarningsAmount': 220000,
            'totalWithdrawnAmount': 210000,
            'openingPayoutBalance': 0,
            'closingPayoutBalance': 10000,
            'pdfUrl': 'https://api.fluup.online/uploads/statements/rider/5/stmt10.pdf',
            'createdAt': '2026-11-01T05:00:00.000Z',
          },
        ],
        'pagination': {'page': 2, 'limit': 1, 'total': 2},
      },
    });
  }

  @override
  Future<BaseResponseModel> generateRiderStatement({
    required String startDate,
    required String endDate,
  }) async {
    generatedDates = {'startDate': startDate, 'endDate': endDate};
    return BaseResponseModel(
      success: true,
      message: 'Earnings statement generated successfully',
      statusCode: 201,
    );
  }

  @override
  Future<String?> downloadRiderStatement(
    int statementId, {
    String? statementNumber,
    String? customUrl,
  }) async {
    downloadedStatementId = statementId;
    return '/storage/emulated/0/Download/${statementNumber ?? 'STMT-$statementId'}.pdf';
  }
}

void main() {
  test('Parses EarningsStatement list & pagination from backend JSON', () {
    final res = RiderStatementsResponse.fromJson({
      'statusCode': 200,
      'message': 'Statements retrieved successfully',
      'response': {
        'data': [
          {
            'id': 1,
            'statementNumber': 'STMT-20261101-RIDER-2-8844',
            'userRole': 'RIDER',
            'periodStart': '2026-11-01',
            'periodEnd': '2026-11-30',
            'totalOrdersCount': 15,
            'grossEarningsAmount': 125050,
            'totalWithdrawnAmount': 100000,
            'openingPayoutBalance': 5000,
            'closingPayoutBalance': 30050,
            'pdfUrl': 'https://api.fluup.online/uploads/stmt.pdf',
            'createdAt': '2026-12-01T00:00:00.000Z',
          },
        ],
        'pagination': {'page': 1, 'limit': 20, 'total': 1},
      },
    });

    expect(res.data.length, 1);
    final stmt = res.data.first;
    expect(stmt.statementNumber, 'STMT-20261101-RIDER-2-8844');
    expect(stmt.totalOrdersCount, 15);
    expect(stmt.grossEarningsRupees, 1250.50);
    expect(stmt.totalWithdrawnRupees, 1000.00);
    expect(stmt.openingBalanceRupees, 50.00);
    expect(stmt.closingBalanceRupees, 300.50);
    expect(stmt.isPdfReady, isTrue);
  });

  test('RiderStatementNotifier loads paginated statements, generates & downloads PDF',
      () async {
    final fakeApi = _FakeStatementApiService();
    final container = ProviderContainer(
      overrides: [apiServiceProvider.overrideWithValue(fakeApi)],
    );
    addTearDown(container.dispose);

    final notifier = container.read(riderStatementProvider.notifier);

    await notifier.loadStatements();
    var state = container.read(riderStatementProvider);
    expect(state.statements.length, 1);
    expect(state.hasMore, isTrue);

    await notifier.loadMoreStatements();
    state = container.read(riderStatementProvider);
    expect(state.statements.length, 2);
    expect(state.hasMore, isFalse);

    final generated = await notifier.generateStatement(
      startDate: DateTime(2026, 11, 1),
      endDate: DateTime(2026, 11, 30),
    );
    expect(generated, isTrue);
    expect(fakeApi.generatedDates, {
      'startDate': '2026-11-01',
      'endDate': '2026-11-30',
    });

    final savedPath = await notifier.downloadStatement(state.statements.first);
    expect(savedPath, contains('STMT-20261101-RIDER-5-1234.pdf'));
    expect(fakeApi.downloadedStatementId, 11);
  });

  testWidgets('ProfileScreen shows Earning Statement menu item under Bank details and opens RiderStatementsScreen',
      (tester) async {
    final fakeApi = _FakeStatementApiService();
    final container = ProviderContainer(
      overrides: [apiServiceProvider.overrideWithValue(fakeApi)],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: ProfileScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('STATEMENTS & REPORTS'), findsNothing);
    expect(find.text('Bank & Payout Details'), findsOneWidget);
    expect(find.text('Earning Statement'), findsOneWidget);

    await tester.ensureVisible(find.text('Earning Statement'));
    await tester.tap(find.text('Earning Statement'));
    await tester.pumpAndSettle();

    expect(find.byType(RiderStatementsScreen), findsOneWidget);
    expect(find.text('Delivery Earnings & Tax Statements'), findsOneWidget);

    await container.read(riderStatementProvider.notifier).loadStatements();
    await tester.pumpAndSettle();

    expect(find.text('Download Statement PDF'), findsWidgets);
  });
}
