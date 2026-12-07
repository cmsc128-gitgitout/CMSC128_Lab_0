import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/trip_history_entry.dart';
import '../providers/transit_provider.dart';
import '../utils/app_theme.dart';
import 'route_results_screen.dart';
import 'plan_trip_screen.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  static const Color _primaryBlue = Color(0xFF0B5CA5);
  static const Color _background = Color(0xFFF2F7FB);
  static const Color _mascotCircle = Color(0xFFDCEBFA);

  @override
  Widget build(BuildContext context) {
    final transit = context.watch<TransitProvider>();
    final trips = transit.tripHistory;

    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _primaryBlue,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        titleTextStyle: const TextStyle(
          color: Colors.white,
          fontSize: 22,
          fontWeight: FontWeight.w500,
        ),
        title: const Text('History'),
        actions: [
          if (trips.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: TextButton(
                onPressed: () => _clearHistory(context, transit),
                style: TextButton.styleFrom(
                  foregroundColor: Colors.white,
                  textStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                child: const Text('Clear'),
              ),
            ),
        ],
      ),
      body: trips.isEmpty
          ? _buildEmptyState(context)
          : _buildTripList(context, transit, trips),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 48),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 96,
                  height: 96,
                  decoration: const BoxDecoration(
                    color: _mascotCircle,
                    shape: BoxShape.circle,
                  ),
                  child: ClipOval(
                    child: Image.asset(
                      'assets/images/mascot_gps_on.png',
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'No trips yet',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF1F2937),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Trips you take will show up here, so you can repeat them in one tap.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(0xFF5F6368),
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const PlanTripScreen(),
                        ),
                      );
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: _primaryBlue,
                      foregroundColor: Colors.white,
                      shape: const StadiumBorder(),
                      textStyle: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    child: const Text('Plan a trip'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTripList(
    BuildContext context,
    TransitProvider transit,
    List<TripHistoryEntry> trips,
  ) {
    final groups = _groupTrips(trips, DateTime.now());
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
      children: [
        for (final group in groups.entries) ...[
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 8),
            child: Text(
              group.key,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.8,
                color: Color(0xFF667085),
              ),
            ),
          ),
          for (final trip in group.value)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _TripHistoryCard(
                entry: trip,
                onGoAgain: () => _goAgain(context, transit, trip),
                onRemove: () => _removeTrip(context, transit, trip),
              ),
            ),
        ],
      ],
    );
  }

  Map<String, List<TripHistoryEntry>> _groupTrips(
    List<TripHistoryEntry> trips,
    DateTime now,
  ) {
    final today = DateTime(now.year, now.month, now.day);
    final weekStart = today.subtract(Duration(days: today.weekday - 1));
    final groups = <String, List<TripHistoryEntry>>{};

    for (final trip in trips) {
      final date = trip.createdAt.toLocal();
      final tripDay = DateTime(date.year, date.month, date.day);
      final label = tripDay == today
          ? 'TODAY'
          : !tripDay.isBefore(weekStart) && !tripDay.isAfter(today)
          ? 'THIS WEEK'
          : 'EARLIER';
      groups.putIfAbsent(label, () => []).add(trip);
    }

    return groups;
  }

  Future<void> _clearHistory(
    BuildContext context,
    TransitProvider transit,
  ) async {
    try {
      await transit.clearTripHistory();
    } on Exception catch (error) {
      if (context.mounted) {
        _showError(context, 'Could not clear History: $error');
      }
    }
  }

  Future<void> _removeTrip(
    BuildContext context,
    TransitProvider transit,
    TripHistoryEntry trip,
  ) async {
    try {
      await transit.removeTripHistory(trip.id);
    } on Exception catch (error) {
      if (context.mounted) {
        _showError(context, 'Could not remove this trip: $error');
      }
    }
  }

  void _goAgain(
    BuildContext context,
    TransitProvider transit,
    TripHistoryEntry trip,
  ) {
    final origin = transit.stopById(trip.originId);
    final destination = transit.stopById(trip.destinationId);
    if (origin == null || destination == null) {
      _showError(
        context,
        'One of the stops for this trip is no longer available.',
      );
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            RouteResultsScreen(origin: origin, destination: destination),
      ),
    );
  }

  void _showError(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}

class _TripHistoryCard extends StatelessWidget {
  const _TripHistoryCard({
    required this.entry,
    required this.onGoAgain,
    required this.onRemove,
  });

  final TripHistoryEntry entry;
  final VoidCallback onGoAgain;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 6, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE0E5EA)),
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 2,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _tripStops()),
              SizedBox(
                width: 32,
                height: 28,
                child: PopupMenuButton<String>(
                  padding: EdgeInsets.zero,
                  tooltip: 'Trip options',
                  icon: const Icon(Icons.more_vert, size: 20),
                  onSelected: (value) {
                    if (value == 'remove') onRemove();
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'remove',
                      child: Text('Remove from history'),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 14, color: Color(0xFFE7EBEF)),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${entry.modeName} · ${entry.durationMinutes} min · ${_formatFare(entry.fare)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11, height: 1.3),
                    ),
                    Text(
                      _formatDateTime(entry.createdAt),
                      style: const TextStyle(
                        fontSize: 10,
                        color: Color(0xFF667085),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 28,
                child: FilledButton.icon(
                  onPressed: onGoAgain,
                  icon: const Icon(Icons.replay, size: 14),
                  label: const Text('Go again'),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFDCEBFA),
                    foregroundColor: AppTheme.primary,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    textStyle: const TextStyle(fontSize: 12),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _tripStops() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 24,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.circle, size: 16, color: AppTheme.primary),
              const SizedBox(height: 3),
              SizedBox(
                key: const ValueKey('history-stop-connector'),
                width: 2,
                height: 8,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(
                    3,
                    (_) => const SizedBox(
                      width: 2,
                      height: 2,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Color(0xFF98A2B3),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 3),
              const Icon(
                Icons.location_on_outlined,
                size: 16,
                color: AppTheme.destination,
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _stopName(entry.originName),
              const SizedBox(height: 9),
              _stopName(entry.destinationName),
            ],
          ),
        ),
      ],
    );
  }

  Widget _stopName(String name) {
    return Text(
      name,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w500,
        height: 1.3,
      ),
    );
  }

  String _formatFare(double fare) =>
      '₱${fare == fare.roundToDouble() ? fare.toStringAsFixed(0) : fare.toStringAsFixed(2)}';

  String _formatDateTime(DateTime value) {
    final date = value.toLocal();
    final now = DateTime.now();
    if (date.year == now.year &&
        date.month == now.month &&
        date.day == now.day) {
      final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
      final minute = date.minute.toString().padLeft(2, '0');
      final period = date.hour < 12 ? 'AM' : 'PM';
      return '$hour:$minute $period';
    }

    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[date.month - 1]} ${date.day}';
  }
}
