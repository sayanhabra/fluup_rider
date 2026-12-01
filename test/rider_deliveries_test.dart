import 'package:adm_rider/core/api/api_service.dart';
import 'package:adm_rider/modules/fulfillment/models/trip_model.dart';
import 'package:adm_rider/modules/fulfillment/providers/fulfillment_provider.dart';
import 'package:adm_rider/modules/fulfillment/screens/trip_details_screen.dart';
import 'package:adm_rider/modules/fulfillment/screens/trips_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeDeliveryApiService extends ApiService {
  final List<Map<String, dynamic>> recordedQueries = [];
  final List<int> recordedDetailOrderIds = [];

  @override
  Future<RiderDeliveriesResponse> getRiderDeliveries({
    int page = 1,
    int limit = 15,
    String? search,
    String? orderStatus,
    String sortBy = 'deliveredAt',
    String sortOrder = 'DESC',
    String? fromDate,
    String? toDate,
  }) async {
    recordedQueries.add({
      'page': page,
      'limit': limit,
      'search': search,
      'orderStatus': orderStatus,
    });

    if (page == 1) {
      return RiderDeliveriesResponse.fromJson({
        'statusCode': 200,
        'message': 'Delivery history retrieved successfully',
        'response': {
          'data': [
            {
              'orderId': 101,
              'orderNumber': 'ORD-101',
              'orderStatus': orderStatus ?? 'DELIVERED',
              'fulfillmentStatus':
                  orderStatus == 'FAILED_DELIVERY' ? 'DELIVERY_FAILED' : 'DELIVERED',
              'storeName': 'Royal Spirits Hub',
              'storeAddress': '12 MG Road',
              'storeLatitude': 12.9716,
              'storeLongitude': 77.5946,
              'deliveryAddress': '44 Indiranagar',
              'deliveryLatitude': 12.9784,
              'deliveryLongitude': 77.6408,
              'recipientName': 'Arjun',
              'distanceKm': 3.4,
              'totalItems': 2,
              'totalVolumeMl': 1500,
              'deliveryFeePaisa': 8500,
              'tipAmountPaisa': 2000,
              'totalEarningsPaisa': 10500,
              'assignedAt': '2026-12-01T04:30:00.000Z',
              'deliveredAt': '2026-12-01T05:00:00.000Z',
              'failedAt': null,
              'createdAt': '2026-12-01T04:20:00.000Z',
            },
          ],
          'pagination': {'page': 1, 'limit': 1, 'total': 2},
        },
      });
    }

    return RiderDeliveriesResponse.fromJson({
      'statusCode': 200,
      'message': 'Delivery history retrieved successfully',
      'response': {
        'data': [
          {
            'orderId': 102,
            'orderNumber': 'ORD-102',
            'orderStatus': 'FAILED_DELIVERY',
            'fulfillmentStatus': 'RETURNED_TO_STORE',
            'storeName': 'City Wine Cellar',
            'storeAddress': '88 Brigade Road',
            'storeLatitude': 12.9719,
            'storeLongitude': 77.6070,
            'deliveryAddress': '9 Koramangala',
            'deliveryLatitude': 12.9352,
            'deliveryLongitude': 77.6245,
            'recipientName': 'Riya',
            'distanceKm': 5.1,
            'totalItems': 1,
            'totalVolumeMl': 750,
            'deliveryFeePaisa': 0,
            'tipAmountPaisa': 0,
            'totalEarningsPaisa': 0,
            'assignedAt': '2026-11-30T10:00:00.000Z',
            'deliveredAt': null,
            'failedAt': '2026-11-30T10:40:00.000Z',
            'createdAt': '2026-11-30T09:50:00.000Z',
          },
        ],
        'pagination': {'page': 2, 'limit': 1, 'total': 2},
      },
    });
  }

  @override
  Future<RiderDeliveryDetailResponse> getRiderDeliveryDetail(int orderId) async {
    recordedDetailOrderIds.add(orderId);
    return RiderDeliveryDetailResponse.fromJson({
      'statusCode': 200,
      'message': 'Delivery detail retrieved successfully',
      'response': {
        'orderId': orderId,
        'orderNumber': 'ORD-$orderId',
        'orderStatus': 'DELIVERED',
        'fulfillmentStatus': 'DELIVERED',
        'storeName': 'Royal Spirits Hub',
        'storeAddress': '12 MG Road',
        'storeLatitude': 12.9716,
        'storeLongitude': 77.5946,
        'deliveryAddress': '44 Indiranagar',
        'deliveryLatitude': 12.9784,
        'deliveryLongitude': 77.6408,
        'recipientName': 'Arjun',
        'distanceKm': 3.4,
        'totalItems': 2,
        'totalVolumeMl': 1500,
        'deliveryFeePaisa': 8500,
        'tipAmountPaisa': 2000,
        'totalEarningsPaisa': 10500,
        'assignedAt': '2026-12-01T04:30:00.000Z',
        'deliveredAt': '2026-12-01T05:00:00.000Z',
        'failedAt': null,
        'createdAt': '2026-12-01T04:20:00.000Z',
        'store': {
          'name': 'Royal Spirits Hub',
          'licenseNumber': 'KA-FL-9988',
          'address': '12 MG Road',
          'phone': '9999999999',
          'latitude': 12.9716,
          'longitude': 77.5946,
        },
        'customer': {
          'name': 'Arjun',
          'phone': '8888888888',
          'deliveryAddress': '44 Indiranagar',
          'pincode': '560038',
          'latitude': 12.9784,
          'longitude': 77.6408,
        },
        'items': [
          {
            'id': 1,
            'productName': 'Single Malt Reserve',
            'variantName': '750ml Bottle',
            'quantity': 2,
            'volumeMl': 1500,
            'productImage': null,
          },
        ],
        'milestones': {
          'assignedAt': '2026-12-01T04:30:00.000Z',
          'acceptedAt': '2026-12-01T04:31:00.000Z',
          'arrivedAtStoreAt': '2026-12-01T04:40:00.000Z',
          'pickedUpAt': '2026-12-01T04:44:00.000Z',
          'arrivedAtCustomerAt': '2026-12-01T04:56:00.000Z',
          'deliveredAt': '2026-12-01T05:00:00.000Z',
          'failedAt': null,
        },
        'failureReason': null,
        'actualDurationMinutes': 30,
        'specialInstructions': 'Call on arrival',
        'invoiceUrl': null,
      },
    });
  }
}

void main() {
  test('Parses IRiderDeliveryDetail and converts milestones & earnings', () {
    final res = RiderDeliveryDetailResponse.fromJson({
      'statusCode': 200,
      'message': 'OK',
      'response': {
        'orderId': 55,
        'orderNumber': 'ORD-55',
        'orderStatus': 'FAILED_DELIVERY',
        'fulfillmentStatus': 'RETURNED_TO_STORE',
        'storeName': 'Corner Spirits',
        'storeAddress': '10 Park St',
        'storeLatitude': 22.55,
        'storeLongitude': 88.35,
        'deliveryAddress': '22 Lake View',
        'deliveryLatitude': 22.52,
        'deliveryLongitude': 88.36,
        'recipientName': 'Dev',
        'distanceKm': 4.2,
        'totalItems': 1,
        'totalVolumeMl': 750,
        'deliveryFeePaisa': 6000,
        'tipAmountPaisa': 1000,
        'totalEarningsPaisa': 7000,
        'assignedAt': '2026-12-01T06:00:00.000Z',
        'deliveredAt': null,
        'failedAt': '2026-12-01T06:35:00.000Z',
        'createdAt': '2026-12-01T05:55:00.000Z',
        'store': {
          'name': 'Corner Spirits',
          'licenseNumber': 'WB-101',
          'address': '10 Park St',
          'phone': null,
          'latitude': 22.55,
          'longitude': 88.35,
        },
        'customer': {
          'name': 'Dev',
          'phone': '7777777777',
          'deliveryAddress': '22 Lake View',
          'pincode': '700029',
          'latitude': 22.52,
          'longitude': 88.36,
        },
        'items': [
          {
            'id': 9,
            'productName': 'Craft Gin',
            'variantName': '750ml',
            'quantity': 1,
            'volumeMl': 750,
            'productImage': null,
          },
        ],
        'milestones': {
          'assignedAt': '2026-12-01T06:00:00.000Z',
          'acceptedAt': '2026-12-01T06:01:00.000Z',
          'arrivedAtStoreAt': '2026-12-01T06:10:00.000Z',
          'pickedUpAt': '2026-12-01T06:14:00.000Z',
          'arrivedAtCustomerAt': '2026-12-01T06:28:00.000Z',
          'deliveredAt': null,
          'failedAt': '2026-12-01T06:35:00.000Z',
        },
        'failureReason': 'Customer unreachable',
        'actualDurationMinutes': 35,
        'specialInstructions': 'Leave at gate',
        'invoiceUrl': null,
      },
    });

    final detail = res.response;
    expect(detail.orderId, 55);
    expect(detail.displayStatus, 'Returned');
    expect(detail.isFailed, isTrue);
    expect(detail.tripEarningsRupees, 60);
    expect(detail.incentiveRupees, 10);
    expect(detail.totalEarningsRupees, 70);
    expect(detail.failureReason, 'Customer unreachable');
    expect(detail.items.single.productName, 'Craft Gin');

    final milestones = detail.milestones.toTripMilestones();
    expect(milestones.length, 6);
    expect(milestones.last.title, 'Delivery Failed');
    expect(milestones.last.isCompleted, isFalse);
  });

  test('FulfillmentNotifier paginates /rider/order-fulfillment/deliveries and fetches detail',
      () async {
    final fakeApi = _FakeDeliveryApiService();
    final container = ProviderContainer(
      overrides: [
        apiServiceProvider.overrideWithValue(fakeApi),
      ],
    );
    addTearDown(container.dispose);

    final notifier = container.read(fulfillmentProvider.notifier);

    await notifier.loadTrips();
    var state = container.read(fulfillmentProvider);
    expect(state.trips.length, 1);
    expect(state.trips.first.orderNumber, 'ORD-101');
    expect(state.hasMoreTrips, isTrue);
    expect(state.tripsPage, 1);
    expect(state.tripsTotal, 2);

    await notifier.loadMoreTrips();
    state = container.read(fulfillmentProvider);
    expect(state.trips.length, 2);
    expect(state.trips.last.orderNumber, 'ORD-102');
    expect(state.trips.last.status, 'Returned');
    expect(state.hasMoreTrips, isFalse);
    expect(state.tripsPage, 2);

    final detail = await notifier.fetchDeliveryDetail(101);
    expect(detail, isNotNull);
    expect(detail!.store.licenseNumber, 'KA-FL-9988');
    expect(fakeApi.recordedDetailOrderIds, [101]);
  });

  testWidgets('TripsScreen filter tabs, pagination footer, and detail navigation work',
      (tester) async {
    final fakeApi = _FakeDeliveryApiService();
    final container = ProviderContainer(
      overrides: [
        apiServiceProvider.overrideWithValue(fakeApi),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: TripsScreen(),
        ),
      ),
    );

    await container.read(fulfillmentProvider.notifier).loadTrips();
    await tester.pumpAndSettle();

    expect(find.text('ORD-101'), findsOneWidget);
    expect(find.text('Royal Spirits Hub'), findsOneWidget);
    expect(find.text('Load more trips'), findsOneWidget);

    await tester.tap(find.text('Load more trips'));
    await tester.pumpAndSettle();

    expect(find.text('ORD-102'), findsOneWidget);
    expect(find.text('Showing 2 of 2 trips'), findsOneWidget);

    await tester.tap(find.text('ORD-101'));
    await tester.pumpAndSettle();

    expect(find.byType(TripDetailsScreen), findsOneWidget);
    expect(find.text('Order ORD-101'), findsOneWidget);
  });
}
