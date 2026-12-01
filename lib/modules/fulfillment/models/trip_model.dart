import 'package:adm_rider/modules/fulfillment/models/rider_active_state_model.dart';
import 'package:intl/intl.dart';

class TripMilestone {
  final String title;
  final String time;
  final bool isCompleted;

  const TripMilestone({
    required this.title,
    required this.time,
    this.isCompleted = true,
  });
}

class TripItem {
  final int orderId;
  final String orderNumber;
  final String dateText;
  final String status; // 'Completed', 'Failed', 'Returned', or 'Cancelled'
  final String earningsText;
  final int tripEarnings;
  final int incentive;
  final List<TripMilestone> milestones;
  final String? storeName;
  final String? deliveryAddress;
  final double? distanceKm;
  final int? totalItems;
  final String? orderStatus;
  final String? fulfillmentStatus;

  const TripItem({
    required this.orderId,
    required this.orderNumber,
    required this.dateText,
    required this.status,
    required this.earningsText,
    required this.tripEarnings,
    required this.incentive,
    required this.milestones,
    this.storeName,
    this.deliveryAddress,
    this.distanceKm,
    this.totalItems,
    this.orderStatus,
    this.fulfillmentStatus,
  });

  bool get isCompleted =>
      status == 'Completed' ||
      orderStatus?.toUpperCase() == 'DELIVERED' ||
      fulfillmentStatus?.toUpperCase() == 'DELIVERED';

  bool get isFailed =>
      status == 'Failed' ||
      status == 'Returned' ||
      orderStatus?.toUpperCase() == 'FAILED_DELIVERY' ||
      fulfillmentStatus?.toUpperCase() == 'DELIVERY_FAILED' ||
      fulfillmentStatus?.toUpperCase() == 'RETURNED_TO_STORE';

  bool get isCancelled =>
      status == 'Cancelled' ||
      orderStatus?.toUpperCase() == 'CANCELLED' ||
      fulfillmentStatus?.toUpperCase() == 'CANCELLED';

  int get totalEarned => tripEarnings + incentive;

  static List<TripItem> getSampleTrips() {
    return [
      const TripItem(
        orderId: 78216,
        orderNumber: '#ORD78216',
        dateText: 'Today, 12:42 PM',
        status: 'Completed',
        earningsText: '₹140',
        tripEarnings: 120,
        incentive: 20,
        milestones: [
          TripMilestone(title: 'Order Accepted', time: '12:01 PM'),
          TripMilestone(title: 'Arrived at Store', time: '12:14 PM'),
          TripMilestone(title: 'Pickup Confirmed', time: '12:18 PM'),
          TripMilestone(title: 'Arrived at Customer', time: '12:35 PM'),
          TripMilestone(title: 'Delivery Completed', time: '12:42 PM'),
        ],
      ),
      const TripItem(
        orderId: 78215,
        orderNumber: '#ORD78215',
        dateText: 'Today, 11:27 AM',
        status: 'Completed',
        earningsText: '₹120',
        tripEarnings: 100,
        incentive: 20,
        milestones: [
          TripMilestone(title: 'Order Accepted', time: '11:00 AM'),
          TripMilestone(title: 'Arrived at Store', time: '11:09 AM'),
          TripMilestone(title: 'Pickup Confirmed', time: '11:13 AM'),
          TripMilestone(title: 'Arrived at Customer', time: '11:22 AM'),
          TripMilestone(title: 'Delivery Completed', time: '11:27 AM'),
        ],
      ),
      const TripItem(
        orderId: 78214,
        orderNumber: '#ORD78214',
        dateText: 'Today, 10:05 AM',
        status: 'Cancelled',
        earningsText: '-',
        tripEarnings: 0,
        incentive: 0,
        milestones: [
          TripMilestone(title: 'Order Accepted', time: '09:50 AM'),
          TripMilestone(title: 'Customer Cancelled', time: '10:05 AM'),
        ],
      ),
      const TripItem(
        orderId: 78213,
        orderNumber: '#ORD78213',
        dateText: 'Today, 9:12 AM',
        status: 'Completed',
        earningsText: '₹160',
        tripEarnings: 130,
        incentive: 30,
        milestones: [
          TripMilestone(title: 'Order Accepted', time: '08:35 AM'),
          TripMilestone(title: 'Arrived at Store', time: '08:48 AM'),
          TripMilestone(title: 'Pickup Confirmed', time: '08:52 AM'),
          TripMilestone(title: 'Arrived at Customer', time: '09:05 AM'),
          TripMilestone(title: 'Delivery Completed', time: '09:12 AM'),
        ],
      ),
    ];
  }
}

// ============================================================================
// BACKEND-ALIGNED MODELS (from alcohol-delivery-system order-fulfillment)
// ============================================================================

/// Mirrors IPaginationMeta in alcohol-delivery-system
class RiderDeliveryPagination {
  final int page;
  final int limit;
  final int total;

  const RiderDeliveryPagination({
    this.page = 1,
    this.limit = 15,
    this.total = 0,
  });

  bool get hasMore => (page * limit) < total;

  factory RiderDeliveryPagination.fromJson(Map<String, dynamic> json) {
    return RiderDeliveryPagination(
      page: (json['page'] as num?)?.toInt() ?? 1,
      limit: (json['limit'] as num?)?.toInt() ?? 15,
      total: (json['total'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Mirrors `IResponse<IPaginationResponse<IRiderDeliveryListItem>>`
class RiderDeliveriesResponse {
  final int statusCode;
  final String message;
  final List<RiderDeliveryListItemModel> data;
  final RiderDeliveryPagination pagination;

  const RiderDeliveriesResponse({
    required this.statusCode,
    required this.message,
    required this.data,
    required this.pagination,
  });

  factory RiderDeliveriesResponse.fromJson(Map<String, dynamic> json) {
    final rawResponse = json['response'] is Map<String, dynamic>
        ? json['response'] as Map<String, dynamic>
        : (json['data'] is Map<String, dynamic>
              ? json['data'] as Map<String, dynamic>
              : json);

    final rawList = rawResponse['data'] as List<dynamic>? ??
        rawResponse['items'] as List<dynamic>? ??
        [];

    final items = rawList
        .whereType<Map>()
        .map((e) => RiderDeliveryListItemModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();

    final paginationJson = rawResponse['pagination'] is Map
        ? Map<String, dynamic>.from(rawResponse['pagination'] as Map)
        : <String, dynamic>{};

    return RiderDeliveriesResponse(
      statusCode: (json['statusCode'] as num?)?.toInt() ?? 200,
      message: json['message']?.toString() ?? '',
      data: items,
      pagination: RiderDeliveryPagination.fromJson(paginationJson),
    );
  }
}

/// Mirrors `IResponse<IRiderDeliveryDetail>`
class RiderDeliveryDetailResponse {
  final int statusCode;
  final String message;
  final RiderDeliveryDetailModel response;

  const RiderDeliveryDetailResponse({
    required this.statusCode,
    required this.message,
    required this.response,
  });

  factory RiderDeliveryDetailResponse.fromJson(Map<String, dynamic> json) {
    final rawResponse = json['response'] is Map
        ? Map<String, dynamic>.from(json['response'] as Map)
        : (json['data'] is Map
              ? Map<String, dynamic>.from(json['data'] as Map)
              : json);

    return RiderDeliveryDetailResponse(
      statusCode: (json['statusCode'] as num?)?.toInt() ?? 200,
      message: json['message']?.toString() ?? '',
      response: RiderDeliveryDetailModel.fromJson(rawResponse),
    );
  }
}

/// Mirrors IRiderDeliveryListItem in alcohol-delivery-system
class RiderDeliveryListItemModel {
  final int orderId;
  final String orderNumber;
  final String orderStatus;
  final String fulfillmentStatus;
  final String storeName;
  final String storeAddress;
  final double storeLatitude;
  final double storeLongitude;
  final String deliveryAddress;
  final double deliveryLatitude;
  final double deliveryLongitude;
  final String recipientName;
  final double? distanceKm;
  final int totalItems;
  final int totalVolumeMl;
  final int deliveryFeePaisa;
  final int tipAmountPaisa;
  final int totalEarningsPaisa;
  final DateTime? assignedAt;
  final DateTime? deliveredAt;
  final DateTime? failedAt;
  final DateTime createdAt;

  const RiderDeliveryListItemModel({
    required this.orderId,
    required this.orderNumber,
    required this.orderStatus,
    required this.fulfillmentStatus,
    required this.storeName,
    required this.storeAddress,
    required this.storeLatitude,
    required this.storeLongitude,
    required this.deliveryAddress,
    required this.deliveryLatitude,
    required this.deliveryLongitude,
    required this.recipientName,
    this.distanceKm,
    required this.totalItems,
    required this.totalVolumeMl,
    required this.deliveryFeePaisa,
    required this.tipAmountPaisa,
    required this.totalEarningsPaisa,
    this.assignedAt,
    this.deliveredAt,
    this.failedAt,
    required this.createdAt,
  });

  factory RiderDeliveryListItemModel.fromJson(Map<String, dynamic> json) {
    return RiderDeliveryListItemModel(
      orderId: (json['orderId'] as num?)?.toInt() ?? 0,
      orderNumber: json['orderNumber']?.toString() ?? '',
      orderStatus: json['orderStatus']?.toString() ?? '',
      fulfillmentStatus: json['fulfillmentStatus']?.toString() ?? '',
      storeName: json['storeName']?.toString() ?? '',
      storeAddress: json['storeAddress']?.toString() ?? '',
      storeLatitude: parseCoordinate(json['storeLatitude']),
      storeLongitude: parseCoordinate(json['storeLongitude']),
      deliveryAddress: json['deliveryAddress']?.toString() ?? '',
      deliveryLatitude: parseCoordinate(json['deliveryLatitude']),
      deliveryLongitude: parseCoordinate(json['deliveryLongitude']),
      recipientName: json['recipientName']?.toString() ?? '',
      distanceKm: (json['distanceKm'] as num?)?.toDouble(),
      totalItems: (json['totalItems'] as num?)?.toInt() ?? 0,
      totalVolumeMl: (json['totalVolumeMl'] as num?)?.toInt() ?? 0,
      deliveryFeePaisa: (json['deliveryFeePaisa'] as num?)?.toInt() ?? 0,
      tipAmountPaisa: (json['tipAmountPaisa'] as num?)?.toInt() ?? 0,
      totalEarningsPaisa: (json['totalEarningsPaisa'] as num?)?.toInt() ?? 0,
      assignedAt: _tryParseDate(json['assignedAt']),
      deliveredAt: _tryParseDate(json['deliveredAt']),
      failedAt: _tryParseDate(json['failedAt']),
      createdAt: _tryParseDate(json['createdAt']) ?? DateTime.now(),
    );
  }

  bool get isCompleted =>
      orderStatus.toUpperCase() == 'DELIVERED' ||
      fulfillmentStatus.toUpperCase() == 'DELIVERED';

  bool get isCancelled =>
      orderStatus.toUpperCase() == 'CANCELLED' ||
      fulfillmentStatus.toUpperCase() == 'CANCELLED';

  bool get isFailed =>
      !isCompleted &&
      !isCancelled &&
      (orderStatus.toUpperCase() == 'FAILED_DELIVERY' ||
          fulfillmentStatus.toUpperCase() == 'DELIVERY_FAILED' ||
          fulfillmentStatus.toUpperCase() == 'RETURNED_TO_STORE');

  String get displayStatus {
    if (isCompleted) return 'Completed';
    if (fulfillmentStatus.toUpperCase() == 'RETURNED_TO_STORE') {
      return 'Returned';
    }
    if (isFailed) return 'Failed';
    if (isCancelled) return 'Cancelled';
    return fulfillmentStatus.isNotEmpty ? fulfillmentStatus : orderStatus;
  }

  DateTime get primaryTimestamp =>
      (deliveredAt ?? failedAt ?? assignedAt ?? createdAt).toLocal();

  String get formattedDateText => formatTripDate(primaryTimestamp);

  int get tripEarningsRupees => (deliveryFeePaisa / 100).round();
  int get incentiveRupees => (tipAmountPaisa / 100).round();
  int get totalEarningsRupees => (totalEarningsPaisa / 100).round();

  String get formattedEarnings =>
      (isFailed || isCancelled) && totalEarningsPaisa <= 0
          ? '-'
          : '₹$totalEarningsRupees';

  TripItem toTripItem() {
    final timeStr = DateFormat('hh:mm a').format(primaryTimestamp);
    final defaultMilestones = isCompleted
        ? [
            if (assignedAt != null)
              TripMilestone(
                title: 'Order Assigned',
                time: DateFormat('hh:mm a').format(assignedAt!.toLocal()),
              ),
            TripMilestone(title: 'Delivery Completed', time: timeStr),
          ]
        : [
            if (assignedAt != null)
              TripMilestone(
                title: 'Order Assigned',
                time: DateFormat('hh:mm a').format(assignedAt!.toLocal()),
              ),
            TripMilestone(
              title: isCancelled ? 'Order Cancelled' : 'Delivery Failed',
              time: timeStr,
              isCompleted: false,
            ),
          ];

    return TripItem(
      orderId: orderId,
      orderNumber: orderNumber.isNotEmpty ? orderNumber : '#ORD$orderId',
      dateText: formattedDateText,
      status: displayStatus,
      earningsText: formattedEarnings,
      tripEarnings: tripEarningsRupees,
      incentive: incentiveRupees,
      milestones: defaultMilestones,
      storeName: storeName,
      deliveryAddress: deliveryAddress,
      distanceKm: distanceKm,
      totalItems: totalItems,
      orderStatus: orderStatus,
      fulfillmentStatus: fulfillmentStatus,
    );
  }
}

/// Mirrors IRiderDeliveryDetail['milestones'] in alcohol-delivery-system
class RiderDeliveryMilestonesModel {
  final DateTime? assignedAt;
  final DateTime? acceptedAt;
  final DateTime? arrivedAtStoreAt;
  final DateTime? pickedUpAt;
  final DateTime? arrivedAtCustomerAt;
  final DateTime? deliveredAt;
  final DateTime? failedAt;

  const RiderDeliveryMilestonesModel({
    this.assignedAt,
    this.acceptedAt,
    this.arrivedAtStoreAt,
    this.pickedUpAt,
    this.arrivedAtCustomerAt,
    this.deliveredAt,
    this.failedAt,
  });

  factory RiderDeliveryMilestonesModel.fromJson(Map<String, dynamic> json) {
    return RiderDeliveryMilestonesModel(
      assignedAt: _tryParseDate(json['assignedAt']),
      acceptedAt: _tryParseDate(json['acceptedAt']),
      arrivedAtStoreAt: _tryParseDate(json['arrivedAtStoreAt']),
      pickedUpAt: _tryParseDate(json['pickedUpAt']),
      arrivedAtCustomerAt: _tryParseDate(json['arrivedAtCustomerAt']),
      deliveredAt: _tryParseDate(json['deliveredAt']),
      failedAt: _tryParseDate(json['failedAt']),
    );
  }

  List<TripMilestone> toTripMilestones({bool isCancelled = false}) {
    final list = <TripMilestone>[];
    String fmt(DateTime dt) => DateFormat('hh:mm a').format(dt.toLocal());

    if (assignedAt != null) {
      list.add(TripMilestone(title: 'Order Assigned', time: fmt(assignedAt!)));
    }
    if (acceptedAt != null) {
      list.add(TripMilestone(title: 'Order Accepted', time: fmt(acceptedAt!)));
    }
    if (arrivedAtStoreAt != null) {
      list.add(
        TripMilestone(title: 'Arrived at Store', time: fmt(arrivedAtStoreAt!)),
      );
    }
    if (pickedUpAt != null) {
      list.add(TripMilestone(title: 'Pickup Confirmed', time: fmt(pickedUpAt!)));
    }
    if (arrivedAtCustomerAt != null) {
      list.add(
        TripMilestone(
          title: 'Arrived at Customer',
          time: fmt(arrivedAtCustomerAt!),
        ),
      );
    }
    if (deliveredAt != null) {
      list.add(
        TripMilestone(title: 'Delivery Completed', time: fmt(deliveredAt!)),
      );
    }
    if (failedAt != null) {
      list.add(
        TripMilestone(
          title: isCancelled ? 'Order Cancelled' : 'Delivery Failed',
          time: fmt(failedAt!),
          isCompleted: false,
        ),
      );
    }

    return list;
  }
}

/// Mirrors IRiderDeliveryDetail in alcohol-delivery-system
class RiderDeliveryDetailModel extends RiderDeliveryListItemModel {
  final ActiveDeliveryStore store;
  final ActiveDeliveryCustomer customer;
  final List<ActiveDeliveryItem> items;
  final RiderDeliveryMilestonesModel milestones;
  final String? failureReason;
  final int? actualDurationMinutes;
  final String? specialInstructions;
  final String? invoiceUrl;

  const RiderDeliveryDetailModel({
    required super.orderId,
    required super.orderNumber,
    required super.orderStatus,
    required super.fulfillmentStatus,
    required super.storeName,
    required super.storeAddress,
    required super.storeLatitude,
    required super.storeLongitude,
    required super.deliveryAddress,
    required super.deliveryLatitude,
    required super.deliveryLongitude,
    required super.recipientName,
    super.distanceKm,
    required super.totalItems,
    required super.totalVolumeMl,
    required super.deliveryFeePaisa,
    required super.tipAmountPaisa,
    required super.totalEarningsPaisa,
    super.assignedAt,
    super.deliveredAt,
    super.failedAt,
    required super.createdAt,
    required this.store,
    required this.customer,
    required this.items,
    required this.milestones,
    this.failureReason,
    this.actualDurationMinutes,
    this.specialInstructions,
    this.invoiceUrl,
  });

  factory RiderDeliveryDetailModel.fromJson(Map<String, dynamic> json) {
    final base = RiderDeliveryListItemModel.fromJson(json);

    final storeJson = json['store'] is Map
        ? Map<String, dynamic>.from(json['store'] as Map)
        : <String, dynamic>{
            'name': base.storeName,
            'address': base.storeAddress,
            'latitude': base.storeLatitude,
            'longitude': base.storeLongitude,
          };

    final customerJson = json['customer'] is Map
        ? Map<String, dynamic>.from(json['customer'] as Map)
        : <String, dynamic>{
            'name': base.recipientName,
            'deliveryAddress': base.deliveryAddress,
            'latitude': base.deliveryLatitude,
            'longitude': base.deliveryLongitude,
          };

    final milestonesJson = json['milestones'] is Map
        ? Map<String, dynamic>.from(json['milestones'] as Map)
        : <String, dynamic>{};

    final itemsList = (json['items'] as List<dynamic>? ?? [])
        .whereType<Map>()
        .map((e) => ActiveDeliveryItem.fromJson(Map<String, dynamic>.from(e)))
        .toList();

    return RiderDeliveryDetailModel(
      orderId: base.orderId,
      orderNumber: base.orderNumber,
      orderStatus: base.orderStatus,
      fulfillmentStatus: base.fulfillmentStatus,
      storeName: base.storeName,
      storeAddress: base.storeAddress,
      storeLatitude: base.storeLatitude,
      storeLongitude: base.storeLongitude,
      deliveryAddress: base.deliveryAddress,
      deliveryLatitude: base.deliveryLatitude,
      deliveryLongitude: base.deliveryLongitude,
      recipientName: base.recipientName,
      distanceKm: base.distanceKm,
      totalItems: base.totalItems,
      totalVolumeMl: base.totalVolumeMl,
      deliveryFeePaisa: base.deliveryFeePaisa,
      tipAmountPaisa: base.tipAmountPaisa,
      totalEarningsPaisa: base.totalEarningsPaisa,
      assignedAt: base.assignedAt,
      deliveredAt: base.deliveredAt,
      failedAt: base.failedAt,
      createdAt: base.createdAt,
      store: ActiveDeliveryStore.fromJson(storeJson),
      customer: ActiveDeliveryCustomer.fromJson(customerJson),
      items: itemsList,
      milestones: RiderDeliveryMilestonesModel.fromJson(milestonesJson),
      failureReason: json['failureReason']?.toString(),
      actualDurationMinutes: (json['actualDurationMinutes'] as num?)?.toInt(),
      specialInstructions: json['specialInstructions']?.toString(),
      invoiceUrl: json['invoiceUrl']?.toString(),
    );
  }
}

DateTime? _tryParseDate(dynamic val) {
  if (val == null) return null;
  return DateTime.tryParse(val.toString());
}

String formatTripDate(DateTime dt) {
  final local = dt.toLocal();
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final dtDay = DateTime(local.year, local.month, local.day);
  final timeStr = DateFormat('hh:mm a').format(local);

  if (dtDay == today) {
    return 'Today, $timeStr';
  } else if (dtDay == today.subtract(const Duration(days: 1))) {
    return 'Yesterday, $timeStr';
  }
  return DateFormat('MMM d, hh:mm a').format(local);
}
