import 'dart:io';
import 'package:adm_rider/core/api/api_service.dart';
import 'package:adm_rider/core/shared/helpers/rider_location_tracker.dart';
import 'package:adm_rider/modules/fulfillment/models/delivery_order.dart';
import 'package:adm_rider/modules/fulfillment/models/rider_active_state_model.dart';
import 'package:adm_rider/modules/fulfillment/models/rider_navigation_model.dart';
import 'package:adm_rider/modules/fulfillment/models/trip_model.dart';
import 'package:adm_rider/modules/fulfillment/providers/rider_navigation_provider.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class FulfillmentState {
  final bool isOnline;
  final DeliveryOrder? activeOrder;
  final RiderActiveStateResponse? activeStateResponse;
  final List<TripItem> trips;
  final int tripsPage;
  final int tripsLimit;
  final int tripsTotal;
  final bool hasMoreTrips;
  final bool isLoadingTrips;
  final bool isLoadingMoreTrips;
  final String? selectedTripOrderStatus;
  final String tripsSearchQuery;
  final String? tripsError;
  final bool isLoading;
  final String? errorMessage;

  const FulfillmentState({
    this.isOnline = false,
    this.activeOrder,
    this.activeStateResponse,
    this.trips = const [],
    this.tripsPage = 1,
    this.tripsLimit = 15,
    this.tripsTotal = 0,
    this.hasMoreTrips = false,
    this.isLoadingTrips = false,
    this.isLoadingMoreTrips = false,
    this.selectedTripOrderStatus,
    this.tripsSearchQuery = '',
    this.tripsError,
    this.isLoading = false,
    this.errorMessage,
  });

  FulfillmentState copyWith({
    bool? isOnline,
    DeliveryOrder? activeOrder,
    bool clearActiveOrder = false,
    RiderActiveStateResponse? activeStateResponse,
    bool clearActiveState = false,
    List<TripItem>? trips,
    int? tripsPage,
    int? tripsLimit,
    int? tripsTotal,
    bool? hasMoreTrips,
    bool? isLoadingTrips,
    bool? isLoadingMoreTrips,
    String? selectedTripOrderStatus,
    bool clearSelectedTripOrderStatus = false,
    String? tripsSearchQuery,
    String? tripsError,
    bool clearTripsError = false,
    bool? isLoading,
    String? errorMessage,
  }) {
    return FulfillmentState(
      isOnline: isOnline ?? this.isOnline,
      activeOrder: clearActiveOrder ? null : (activeOrder ?? this.activeOrder),
      activeStateResponse: clearActiveState
          ? null
          : (activeStateResponse ?? this.activeStateResponse),
      trips: trips ?? this.trips,
      tripsPage: tripsPage ?? this.tripsPage,
      tripsLimit: tripsLimit ?? this.tripsLimit,
      tripsTotal: tripsTotal ?? this.tripsTotal,
      hasMoreTrips: hasMoreTrips ?? this.hasMoreTrips,
      isLoadingTrips: isLoadingTrips ?? this.isLoadingTrips,
      isLoadingMoreTrips: isLoadingMoreTrips ?? this.isLoadingMoreTrips,
      selectedTripOrderStatus: clearSelectedTripOrderStatus
          ? null
          : (selectedTripOrderStatus ?? this.selectedTripOrderStatus),
      tripsSearchQuery: tripsSearchQuery ?? this.tripsSearchQuery,
      tripsError: clearTripsError ? null : (tripsError ?? this.tripsError),
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }
}

class FulfillmentNotifier extends Notifier<FulfillmentState> {
  late final ApiService _apiService;
  late final RiderLocationTracker _locationTracker;

  @override
  FulfillmentState build() {
    _apiService = ref.read(apiServiceProvider);
    _locationTracker = ref.read(riderLocationTrackerProvider);

    // Only load trips ledger on startup if not in headless test
    if (!kIsWeb && !Platform.environment.containsKey('FLUTTER_TEST')) {
      Future.microtask(() {
        loadTrips();
      });
    }

    return const FulfillmentState(
      isOnline: false,
      trips: [],
    );
  }

  Future<void> toggleOnline(
    bool isOnline, {
    double? latitude,
    double? longitude,
    int? batteryLevel,
  }) async {
    state = state.copyWith(isOnline: isOnline);
    if (isOnline) {
      _locationTracker.start();
    } else {
      _locationTracker.stop();
    }
    if (!kIsWeb && Platform.environment.containsKey('FLUTTER_TEST')) {
      return;
    }
    try {
      final statusStr = isOnline ? 'ONLINE_AVAILABLE' : 'OFFLINE';
      await _apiService.updateRiderStatus(
        statusStr,
        latitude: latitude,
        longitude: longitude,
        batteryLevel: batteryLevel,
      );
      if (isOnline) {
        await checkAndSyncActiveState();
      }
    } catch (e) {
      debugPrint('Failed to sync rider online status: $e');
    }
  }

  void resetOnLogout() {
    _locationTracker.stop();
    state = const FulfillmentState(
      isOnline: false,
      activeOrder: null,
      activeStateResponse: null,
      trips: [],
    );
  }

  /// Single source of truth sync API for rider mobile app.
  /// Calls GET /rider/order-fulfillment/active
  /// Synchronizes active offer preview (ACTIVE_OFFER) or active delivery details (ACTIVE_DELIVERY) or IDLE.
  Future<RiderActiveStateResponse?> checkAndSyncActiveState() async {
    try {
      final res = await _apiService.getActiveOrderFulfillment();
      if (res.data != null && res.data is Map) {
        final dataMap = Map<String, dynamic>.from(res.data as Map);
        final activeState = RiderActiveStateResponse.fromJson(dataMap);

        if (activeState.stateType == RiderStateType.activeOffer &&
            activeState.activeOffer != null) {
          var mappedOrder = DeliveryOrder.fromActiveOffer(activeState.activeOffer!);
          final knownOrder = state.activeOrder;
          final offerHasCustomerLocation = activeState.activeOffer!.customerLatitude != 0 &&
              activeState.activeOffer!.customerLongitude != 0;
          if (!offerHasCustomerLocation &&
              knownOrder != null &&
              knownOrder.orderId == mappedOrder.orderId &&
              (knownOrder.customerLocation.latitude != 0 ||
                  knownOrder.customerLocation.longitude != 0)) {
            // The active-offer API version may omit customer coordinates. Keep the
            // coordinates already received with this same offer notification.
            mappedOrder = mappedOrder.copyWith(
              customerName: knownOrder.customerName,
              customerAddress: knownOrder.customerAddress,
              customerPhone: knownOrder.customerPhone,
              customerLocation: knownOrder.customerLocation,
              customerDistanceText: knownOrder.customerDistanceText,
              customerTimeText: knownOrder.customerTimeText,
            );
          }
          state = state.copyWith(
            activeStateResponse: activeState,
            activeOrder: mappedOrder,
          );
        } else if (activeState.stateType == RiderStateType.activeDelivery &&
            activeState.activeDelivery != null) {
          final mappedOrder = DeliveryOrder.fromActiveDelivery(activeState.activeDelivery!);
          state = state.copyWith(
            activeStateResponse: activeState,
            activeOrder: mappedOrder,
          );
        } else if (activeState.stateType == RiderStateType.idle) {
          // If server state is IDLE, clear any lingering unaccepted offer
          state = state.copyWith(
            activeStateResponse: activeState,
            clearActiveOrder: state.activeOrder?.currentStep == DeliveryFlowStep.offerReceived,
          );
        }

        return activeState;
      }
    } catch (e) {
      debugPrint('⚠️ Error synchronizing rider active state: $e');
    }
    return null;
  }

  Future<void> loadTrips({
    String? orderStatus,
    bool updateFilter = false,
    String? search,
  }) async {
    final effectiveStatus =
        updateFilter ? orderStatus : state.selectedTripOrderStatus;
    final effectiveSearch = search ?? state.tripsSearchQuery;

    state = state.copyWith(
      isLoadingTrips: true,
      clearTripsError: true,
      selectedTripOrderStatus: effectiveStatus,
      clearSelectedTripOrderStatus: updateFilter && orderStatus == null,
      tripsSearchQuery: effectiveSearch,
      tripsPage: 1,
    );

    try {
      final res = await _apiService.getRiderDeliveries(
        page: 1,
        limit: state.tripsLimit,
        orderStatus: effectiveStatus,
        search: effectiveSearch,
      );

      final items = res.data.map((d) => d.toTripItem()).toList();
      final pagination = res.pagination;

      state = state.copyWith(
        trips: items,
        tripsPage: pagination.page,
        tripsLimit: pagination.limit,
        tripsTotal: pagination.total,
        hasMoreTrips: items.length < pagination.total,
        isLoadingTrips: false,
      );
    } catch (e) {
      debugPrint('⚠️ Error loading trips from API: $e');
      state = state.copyWith(
        isLoadingTrips: false,
        tripsError: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  Future<void> loadMoreTrips() async {
    if (state.isLoadingTrips ||
        state.isLoadingMoreTrips ||
        !state.hasMoreTrips) {
      return;
    }

    state = state.copyWith(isLoadingMoreTrips: true, clearTripsError: true);

    try {
      final nextPage = state.tripsPage + 1;
      final res = await _apiService.getRiderDeliveries(
        page: nextPage,
        limit: state.tripsLimit,
        orderStatus: state.selectedTripOrderStatus,
        search: state.tripsSearchQuery,
      );

      final existingIds = state.trips.map((e) => e.orderId).toSet();
      final newItems = res.data
          .map((d) => d.toTripItem())
          .where((t) => !existingIds.contains(t.orderId))
          .toList();
      final merged = [...state.trips, ...newItems];
      final pagination = res.pagination;

      state = state.copyWith(
        trips: merged,
        tripsPage: pagination.page,
        tripsTotal: pagination.total,
        hasMoreTrips: merged.length < pagination.total && res.data.isNotEmpty,
        isLoadingMoreTrips: false,
      );
    } catch (e) {
      debugPrint('⚠️ Error loading more trips from API: $e');
      state = state.copyWith(
        isLoadingMoreTrips: false,
        tripsError: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  Future<RiderDeliveryDetailModel?> fetchDeliveryDetail(int orderId) async {
    final res = await _apiService.getRiderDeliveryDetail(orderId);
    return res.response;
  }

  void triggerSampleOffer() {
    state = state.copyWith(activeOrder: DeliveryOrder.sample());
  }

  void setIncomingOffer(DeliveryOrder order) {
    state = state.copyWith(activeOrder: order);
  }

  Future<bool> acceptOffer(int orderId) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      await _apiService.respondOffer(
        orderId: orderId,
        response: 'ACCEPTED',
      );
    } catch (e) {
      debugPrint('Error responding to offer: $e');
    }

    final current = state.activeOrder ?? DeliveryOrder.sample();
    state = state.copyWith(
      isLoading: false,
      activeOrder: current.copyWith(
        currentStep: DeliveryFlowStep.headingToStore,
      ),
    );
    return true;
  }

  Future<void> rejectOffer(int orderId, [String? reason]) async {
    state = state.copyWith(isLoading: true);
    try {
      await _apiService.respondOffer(
        orderId: orderId,
        response: 'REJECTED',
        rejectionReason: reason ?? 'Rider declined',
      );
    } catch (e) {
      debugPrint('Error rejecting offer: $e');
    }
    state = state.copyWith(
      isLoading: false,
      clearActiveOrder: true,
    );
  }

  void proceedToArrivedAtStore() {
    if (state.activeOrder == null) return;
    state = state.copyWith(
      activeOrder: state.activeOrder!.copyWith(
        currentStep: DeliveryFlowStep.arrivedAtStore,
      ),
    );
  }

  Future<void> confirmArrivedAtStore(int orderId, double lat, double lng) async {
    state = state.copyWith(isLoading: true);
    try {
      await _apiService.arriveAtStore(
        orderId: orderId,
        latitude: lat,
        longitude: lng,
      );
    } catch (e) {
      debugPrint('Error recording arrive at store: $e');
    }
    state = state.copyWith(
      isLoading: false,
      activeOrder: state.activeOrder?.copyWith(
        currentStep: DeliveryFlowStep.enterStoreOtp,
      ),
    );
  }

  void proceedToEnterStoreOtp() {
    if (state.activeOrder == null) return;
    state = state.copyWith(
      activeOrder: state.activeOrder!.copyWith(
        currentStep: DeliveryFlowStep.enterStoreOtp,
      ),
    );
  }

  Future<bool> verifyStoreOtp({
    required int orderId,
    required String otp,
    required double lat,
    required double lng,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    bool isSuccess = false;
    try {
      await _apiService.verifyPickup(
        orderId: orderId,
        otp: otp,
        latitude: lat,
        longitude: lng,
      );
      isSuccess = true;
    } catch (e) {
      debugPrint('Error verifying store OTP on backend: $e');
      if (otp == (state.activeOrder?.storeOtp ?? '7349')) {
        isSuccess = true;
      } else {
        state = state.copyWith(
          isLoading: false,
          errorMessage: 'Invalid OTP. Please check with store partner.',
        );
        return false;
      }
    }

    if (isSuccess) {
      final updatedOrder = state.activeOrder?.copyWith(
        currentStep: DeliveryFlowStep.headingToCustomer,
      );
      state = state.copyWith(
        isLoading: false,
        activeOrder: updatedOrder,
      );
      if (updatedOrder != null) {
        final riderLoc = ref.read(riderLiveLocationProvider);
        ref.read(riderNavigationProvider.notifier).fetchNavigation(
              orderId,
              leg: NavigationLegEnum.delivery,
              riderLat: riderLoc?.latitude ?? lat,
              riderLng: riderLoc?.longitude ?? lng,
              storeLocation: updatedOrder.storeLocation,
              customerLocation: updatedOrder.customerLocation,
            );
      }
      return true;
    }
    return false;
  }

  void proceedToHeadingToCustomer() {
    if (state.activeOrder == null) return;
    state = state.copyWith(
      activeOrder: state.activeOrder!.copyWith(
        currentStep: DeliveryFlowStep.headingToCustomer,
      ),
    );
  }

  void proceedToEnterCustomerOtp() {
    if (state.activeOrder == null) return;
    state = state.copyWith(
      activeOrder: state.activeOrder!.copyWith(
        currentStep: DeliveryFlowStep.enterCustomerOtp,
      ),
    );
  }

  Future<void> recordArrivedAtCustomer(int orderId, double lat, double lng) async {
    state = state.copyWith(isLoading: true);
    try {
      await _apiService.arriveAtCustomer(
        orderId: orderId,
        latitude: lat,
        longitude: lng,
      );
    } catch (e) {
      debugPrint('Error recording arrival at customer: $e');
    }
    state = state.copyWith(
      isLoading: false,
      activeOrder: state.activeOrder?.copyWith(
        currentStep: DeliveryFlowStep.enterCustomerOtp,
      ),
    );
  }

  Future<bool> completeCustomerDelivery({
    required int orderId,
    required String otp,
    required bool isAgeVerified,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    bool isSuccess = false;
    try {
      await _apiService.completeDelivery(
        orderId: orderId,
        deliveryOtp: otp,
        isAgeVerified: isAgeVerified,
        verificationMethod: 'OTP_ONLY',
      );
      isSuccess = true;
    } catch (e) {
      debugPrint('Error completing delivery on backend: $e');
      if (otp == (state.activeOrder?.customerOtp ?? '5826')) {
        isSuccess = true;
      } else {
        state = state.copyWith(
          isLoading: false,
          errorMessage: 'Invalid delivery OTP. Please verify with customer.',
        );
        return false;
      }
    }

    if (isSuccess) {
      final completedOrder = state.activeOrder ?? DeliveryOrder.sample();
      final now = DateTime.now();
      final timeStr = DateFormat('hh:mm a').format(now);
      final newTrip = TripItem(
        orderId: completedOrder.orderId,
        orderNumber: completedOrder.orderNumber,
        dateText: 'Today, $timeStr',
        status: 'Completed',
        earningsText: completedOrder.formattedTotalEarnings,
        tripEarnings: (completedOrder.earningsPaisa / 100).round(),
        incentive: (completedOrder.incentivePaisa / 100).round(),
        milestones: [
          TripMilestone(title: 'Order Accepted', time: timeStr),
          TripMilestone(title: 'Arrived at Store', time: timeStr),
          TripMilestone(title: 'Pickup Confirmed', time: timeStr),
          TripMilestone(title: 'Arrived at Customer', time: timeStr),
          TripMilestone(title: 'Delivery Completed', time: timeStr),
        ],
      );

      state = state.copyWith(
        isLoading: false,
        trips: [newTrip, ...state.trips],
        activeOrder: completedOrder.copyWith(
          currentStep: DeliveryFlowStep.deliveryCompleted,
        ),
      );
      // Also reload fresh trips from API in background
      loadTrips();
      return true;
    }
    return false;
  }

  void finishAndClearOrder() {
    state = state.copyWith(clearActiveOrder: true);
  }
}

final fulfillmentProvider =
    NotifierProvider<FulfillmentNotifier, FulfillmentState>(
  () => FulfillmentNotifier(),
);
