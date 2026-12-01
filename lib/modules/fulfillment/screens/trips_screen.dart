import 'dart:async';
import 'dart:io';
import 'package:adm_rider/core/config/brand.dart';
import 'package:adm_rider/modules/fulfillment/models/trip_model.dart';
import 'package:adm_rider/modules/fulfillment/providers/fulfillment_provider.dart';
import 'package:adm_rider/modules/fulfillment/screens/trip_details_screen.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class TripsScreen extends ConsumerStatefulWidget {
  const TripsScreen({super.key});

  @override
  ConsumerState<TripsScreen> createState() => _TripsScreenState();
}

class _TripsScreenState extends ConsumerState<TripsScreen> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;
  String _selectedTab = 'All';

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    if (!kIsWeb && !Platform.environment.containsKey('FLUTTER_TEST')) {
      Future.microtask(() {
        ref
            .read(fulfillmentProvider.notifier)
            .loadTrips(
              orderStatus: _mapTabToOrderStatus(_selectedTab),
              updateFilter: true,
            );
      });
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final pos = _scrollController.position;
    if (pos.pixels >= pos.maxScrollExtent - 200) {
      ref.read(fulfillmentProvider.notifier).loadMoreTrips();
    }
  }

  String? _mapTabToOrderStatus(String tab) {
    return switch (tab) {
      'Completed' => 'DELIVERED',
      'Failed' => 'FAILED_DELIVERY',
      'Cancelled' => 'CANCELLED',
      _ => null,
    };
  }

  void _onTabSelected(String label) {
    if (_selectedTab == label) return;
    setState(() => _selectedTab = label);
    ref
        .read(fulfillmentProvider.notifier)
        .loadTrips(
          orderStatus: _mapTabToOrderStatus(label),
          updateFilter: true,
          search: _searchController.text,
        );
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      ref
          .read(fulfillmentProvider.notifier)
          .loadTrips(
            orderStatus: _mapTabToOrderStatus(_selectedTab),
            updateFilter: true,
            search: value,
          );
    });
  }

  Future<void> _onRefresh() {
    return ref
        .read(fulfillmentProvider.notifier)
        .loadTrips(
          orderStatus: _mapTabToOrderStatus(_selectedTab),
          updateFilter: true,
          search: _searchController.text,
        );
  }

  @override
  Widget build(BuildContext context) {
    final fulfillment = ref.watch(fulfillmentProvider);
    final trips = fulfillment.trips;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Brand.red,
        elevation: 0,
        title: const Text(
          'Trips',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          // Search Bar & Filter Tabs: All, Completed, Failed, Cancelled
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  onChanged: _onSearchChanged,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Search by order # or store name',
                    hintStyle: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF94A3B8),
                    ),
                    prefixIcon: const Icon(
                      Icons.search,
                      size: 20,
                      color: Color(0xFF64748B),
                    ),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(
                              Icons.close,
                              size: 18,
                              color: Color(0xFF64748B),
                            ),
                            onPressed: () {
                              _searchController.clear();
                              setState(() {});
                              _onSearchChanged('');
                            },
                          )
                        : null,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    filled: true,
                    fillColor: const Color(0xFFF1F5F9),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildTab('All'),
                      const SizedBox(width: 8),
                      _buildTab('Completed'),
                      const SizedBox(width: 8),
                      _buildTab('Failed'),
                      const SizedBox(width: 8),
                      _buildTab('Cancelled'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // Trips list with pagination
          Expanded(
            child: RefreshIndicator(
              onRefresh: _onRefresh,
              color: Brand.red,
              child: _buildBody(fulfillment, trips),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(FulfillmentState fulfillment, List<TripItem> trips) {
    if (fulfillment.isLoadingTrips && trips.isEmpty) {
      return const Center(child: CircularProgressIndicator(color: Brand.red));
    }

    if (fulfillment.tripsError != null && trips.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 100),
          Icon(
            Icons.error_outline,
            size: 48,
            color: Colors.red.withValues(alpha: 0.7),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              fulfillment.tripsError!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFF64748B)),
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: ElevatedButton(
              onPressed: _onRefresh,
              style: ElevatedButton.styleFrom(
                backgroundColor: Brand.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Retry'),
            ),
          ),
        ],
      );
    }

    if (trips.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(height: 120),
          Center(
            child: Text(
              'No trips found',
              style: TextStyle(color: Color(0xFF94A3B8)),
            ),
          ),
        ],
      );
    }

    final showFooter =
        fulfillment.isLoadingMoreTrips ||
        fulfillment.hasMoreTrips ||
        fulfillment.tripsTotal > 0;

    return ListView.separated(
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: trips.length + (showFooter ? 1 : 0),
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        if (index >= trips.length) {
          return _buildPaginationFooter(fulfillment, trips.length);
        }
        final trip = trips[index];
        return _buildTripCard(context, trip);
      },
    );
  }

  Widget _buildPaginationFooter(FulfillmentState fulfillment, int loadedCount) {
    if (fulfillment.isLoadingMoreTrips) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: Brand.red,
            ),
          ),
        ),
      );
    }

    if (fulfillment.hasMoreTrips) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Center(
          child: TextButton(
            onPressed: () =>
                ref.read(fulfillmentProvider.notifier).loadMoreTrips(),
            child: const Text(
              'Load more trips',
              style: TextStyle(color: Brand.red, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      );
    }

    if (fulfillment.tripsTotal > 0) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Center(
          child: Text(
            'Showing $loadedCount of ${fulfillment.tripsTotal} trips',
            style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
          ),
        ),
      );
    }

    return const SizedBox.shrink();
  }

  Widget _buildTab(String label) {
    final isSelected = _selectedTab == label;
    return GestureDetector(
      onTap: () => _onTabSelected(label),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? Brand.red : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? Brand.red : const Color(0xFFE2E8F0),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? Colors.white : const Color(0xFF64748B),
          ),
        ),
      ),
    );
  }

  Widget _buildTripCard(BuildContext context, TripItem trip) {
    final statusColor = trip.isCompleted
        ? Brand.green
        : (trip.isFailed ? Colors.orange.shade700 : Colors.red);

    return InkWell(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => TripDetailsScreen(trip: trip)),
        );
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // Red bag icon in light-red rounded square
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Brand.redLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.shopping_bag_outlined,
                color: Brand.red,
                size: 24,
              ),
            ),
            const SizedBox(width: 14),

            // Order Number, Store Name & Date
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    trip.orderNumber,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  if (trip.storeName != null && trip.storeName!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      trip.storeName!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF334155),
                      ),
                    ),
                  ],
                  const SizedBox(height: 3),
                  Text(
                    [
                      trip.dateText,
                      if (trip.distanceKm != null)
                        '${trip.distanceKm!.toStringAsFixed(1)} km',
                      if (trip.totalItems != null && trip.totalItems! > 0)
                        '${trip.totalItems} item${trip.totalItems == 1 ? '' : 's'}',
                    ].join(' • '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),

            // Status Badge & Amount
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    trip.status,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: statusColor,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  trip.earningsText,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E293B),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
