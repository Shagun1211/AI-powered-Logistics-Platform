import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'services/tracking_service.dart';
import 'services/booking_service.dart';

class CustomerTrackingScreen extends StatefulWidget {
  const CustomerTrackingScreen({super.key});

  @override
  State<CustomerTrackingScreen> createState() => _CustomerTrackingScreenState();
}

class _CustomerTrackingScreenState extends State<CustomerTrackingScreen> {
  bool _isLoading = true;
  String? _error;
  Booking? _booking;
  TrackedLocation? _location;
  final MapController _mapController = MapController();

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final booking = await BookingService.getMostRecentActiveBooking();

      if (booking == null) {
        if (!mounted) return;
        setState(() {
          _error = "You don't have any active orders to track right now.";
          _isLoading = false;
        });
        return;
      }

      final initialLocation = await TrackingService.getLatestLocation(booking.bookingId);

      if (!mounted) return;
      setState(() {
        _booking = booking;
        _location = initialLocation;
        _isLoading = false;
      });

      TrackingService.connectAndSubscribe(
        bookingId: booking.bookingId,
        onLocationUpdate: (loc) {
          if (!mounted) return;
          setState(() => _location = loc);
          _mapController.move(LatLng(loc.lat, loc.lng), _mapController.camera.zoom);
        },
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceAll('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    TrackingService.disconnect();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFF),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? _NoTrackingState(message: _error!, onBack: () => Navigator.pop(context))
                : _buildMapView(),
      ),
    );
  }

  Widget _buildMapView() {
    final hasLocation = _location != null;
    final center = hasLocation
        ? LatLng(_location!.lat, _location!.lng)
        : const LatLng(28.6139, 77.2090); 

    return Stack(
      children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: center,
            initialZoom: 14,
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.example.flutter_application_1',
            ),
            if (hasLocation)
              MarkerLayer(
                markers: [
                  Marker(
                    point: center,
                    width: 40,
                    height: 40,
                    child: Transform.rotate(
                      angle: _location!.heading * (3.14159265 / 180),
                      child: const Icon(
                        Icons.navigation_rounded,
                        color: Color(0xFF00C853),
                        size: 36,
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),
        Positioned(
          top: 16,
          left: 16,
          child: GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              height: 42,
              width: 42,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 14, offset: const Offset(0, 5)),
                ],
              ),
              child: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF071A4D), size: 18),
            ),
          ),
        ),
        if (!hasLocation)
          Positioned(
            top: 70,
            left: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 12, offset: const Offset(0, 4)),
                ],
              ),
              child: const Text(
                'Waiting for the driver\'s GPS signal\u2026',
                style: TextStyle(fontSize: 13, color: Color(0xFF6B7280)),
              ),
            ),
          ),
        Align(
          alignment: Alignment.bottomCenter,
          child: _TrackingInfoCard(booking: _booking!, location: _location),
        ),
      ],
    );
  }
}

class _TrackingInfoCard extends StatelessWidget {
  final Booking booking;
  final TrackedLocation? location;

  const _TrackingInfoCard({required this.booking, required this.location});

  @override
  Widget build(BuildContext context) {
    final eta = location?.eta;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(topLeft: Radius.circular(28), topRight: Radius.circular(28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Booking ${booking.bookingId}',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF6B7280)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(color: const Color(0xFFFFF6E0), borderRadius: BorderRadius.circular(14)),
                child: Text(
                  booking.status.replaceAll('_', ' ').toUpperCase(),
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFFB27A0B)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (eta != null) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Estimated arrival', style: TextStyle(fontSize: 12, color: Color(0xFF9CA3AF))),
                    const SizedBox(height: 2),
                    Text(
                      eta.formattedEta,
                      style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Color(0xFF071A4D)),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text('Distance left', style: TextStyle(fontSize: 12, color: Color(0xFF9CA3AF))),
                    const SizedBox(height: 2),
                    Text(
                      eta.formattedDistance,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF071A4D)),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
          ] else
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text('Calculating ETA\u2026', style: TextStyle(fontSize: 14, color: Color(0xFF9CA3AF))),
            ),
          Row(
            children: [
              const Icon(Icons.radio_button_checked_rounded, color: Color(0xFF00C6FF), size: 16),
              const SizedBox(width: 8),
              Expanded(child: Text(booking.pickupLocation, style: const TextStyle(fontSize: 13, color: Color(0xFF071A4D)))),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(Icons.location_on_rounded, color: Color(0xFF00C853), size: 16),
              const SizedBox(width: 8),
              Expanded(child: Text(booking.dropLocation, style: const TextStyle(fontSize: 13, color: Color(0xFF071A4D)))),
            ],
          ),
        ],
      ),
    );
  }
}

class _NoTrackingState extends StatelessWidget {
  final String message;
  final VoidCallback onBack;

  const _NoTrackingState({required this.message, required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.map_outlined, size: 56, color: Colors.grey.shade300),
            const SizedBox(height: 16),
            Text(message, textAlign: TextAlign.center, style: TextStyle(fontSize: 15, color: Colors.grey.shade600)),
            const SizedBox(height: 20),
            ElevatedButton(onPressed: onBack, child: const Text('Go Back')),
          ],
        ),
      ),
    );
  }
}