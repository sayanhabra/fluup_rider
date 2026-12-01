import 'package:intl/intl.dart';

/// Mirrors EarningsStatement entity from alcohol-delivery-system
class RiderStatement {
  final int id;
  final String statementNumber;
  final String userRole;
  final DateTime? periodStart;
  final DateTime? periodEnd;
  final int totalOrdersCount;
  final int grossEarningsAmount; // in integer paisa
  final int totalWithdrawnAmount; // in integer paisa
  final int openingPayoutBalance; // in integer paisa
  final int closingPayoutBalance; // in integer paisa
  final String? pdfUrl;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const RiderStatement({
    required this.id,
    required this.statementNumber,
    this.userRole = 'RIDER',
    this.periodStart,
    this.periodEnd,
    this.totalOrdersCount = 0,
    required this.grossEarningsAmount,
    this.totalWithdrawnAmount = 0,
    this.openingPayoutBalance = 0,
    this.closingPayoutBalance = 0,
    this.pdfUrl,
    this.createdAt,
    this.updatedAt,
  });

  double get grossEarningsRupees => grossEarningsAmount / 100.0;
  double get totalWithdrawnRupees => totalWithdrawnAmount / 100.0;
  double get openingBalanceRupees => openingPayoutBalance / 100.0;
  double get closingBalanceRupees => closingPayoutBalance / 100.0;

  String get formattedGrossEarnings =>
      NumberFormat.currency(symbol: '₹', decimalDigits: 2)
          .format(grossEarningsRupees);

  String get formattedTotalWithdrawn =>
      NumberFormat.currency(symbol: '₹', decimalDigits: 2)
          .format(totalWithdrawnRupees);

  String get formattedOpeningBalance =>
      NumberFormat.currency(symbol: '₹', decimalDigits: 2)
          .format(openingBalanceRupees);

  String get formattedClosingBalance =>
      NumberFormat.currency(symbol: '₹', decimalDigits: 2)
          .format(closingBalanceRupees);

  String get periodText {
    if (periodStart == null || periodEnd == null) {
      return 'Earnings Statement';
    }
    final startFmt = DateFormat('dd MMM yyyy').format(periodStart!.toLocal());
    final endFmt = DateFormat('dd MMM yyyy').format(periodEnd!.toLocal());
    return '$startFmt – $endFmt';
  }

  String get formattedCreatedAt {
    if (createdAt == null) return '';
    return DateFormat('dd MMM yyyy, hh:mm a').format(createdAt!.toLocal());
  }

  bool get isPdfReady => pdfUrl != null && pdfUrl!.trim().isNotEmpty;

  factory RiderStatement.fromJson(Map<String, dynamic> json) {
    final id = (json['id'] as num?)?.toInt() ?? 0;
    return RiderStatement(
      id: id,
      statementNumber: json['statementNumber']?.toString() ??
          json['statementNo']?.toString() ??
          'STMT-$id',
      userRole: json['userRole']?.toString() ?? 'RIDER',
      periodStart: _parseDate(json['periodStart'] ?? json['startDate']),
      periodEnd: _parseDate(json['periodEnd'] ?? json['endDate']),
      totalOrdersCount: (json['totalOrdersCount'] as num?)?.toInt() ??
          (json['totalOrders'] as num?)?.toInt() ??
          0,
      grossEarningsAmount: (json['grossEarningsAmount'] as num?)?.toInt() ??
          (json['grossEarningsPaisa'] as num?)?.toInt() ??
          (json['grossRevenue'] as num?)?.toInt() ??
          0,
      totalWithdrawnAmount: (json['totalWithdrawnAmount'] as num?)?.toInt() ??
          (json['totalWithdrawnPaisa'] as num?)?.toInt() ??
          0,
      openingPayoutBalance: (json['openingPayoutBalance'] as num?)?.toInt() ??
          (json['openingPayoutBalancePaisa'] as num?)?.toInt() ??
          0,
      closingPayoutBalance: (json['closingPayoutBalance'] as num?)?.toInt() ??
          (json['closingPayoutBalancePaisa'] as num?)?.toInt() ??
          0,
      pdfUrl: json['pdfUrl']?.toString() ??
          json['downloadUrl']?.toString() ??
          json['url']?.toString(),
      createdAt: _parseDate(json['createdAt']),
      updatedAt: _parseDate(json['updatedAt']),
    );
  }
}

class RiderStatementsResponse {
  final List<RiderStatement> data;
  final int page;
  final int limit;
  final int total;

  const RiderStatementsResponse({
    required this.data,
    this.page = 1,
    this.limit = 20,
    this.total = 0,
  });

  bool get hasMore => (page * limit) < total;

  factory RiderStatementsResponse.fromJson(Map<String, dynamic> json) {
    final responseMap =
        json['response'] is Map<String, dynamic> ? json['response'] as Map<String, dynamic> : json;

    final rawList = responseMap['data'] as List<dynamic>? ??
        responseMap['items'] as List<dynamic>? ??
        [];

    final pagination = responseMap['pagination'] is Map
        ? Map<String, dynamic>.from(responseMap['pagination'] as Map)
        : <String, dynamic>{};

    return RiderStatementsResponse(
      data: rawList
          .whereType<Map>()
          .map((e) => RiderStatement.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      page: (pagination['page'] as num?)?.toInt() ?? 1,
      limit: (pagination['limit'] as num?)?.toInt() ?? 20,
      total: (pagination['total'] as num?)?.toInt() ?? rawList.length,
    );
  }
}

DateTime? _parseDate(dynamic val) {
  if (val == null) return null;
  return DateTime.tryParse(val.toString());
}
