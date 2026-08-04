import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'services/tracking_service.dart';
import 'services/booking_service.dart';
import 'services/auth_service.dart';

class DriverNavigationScreen extends StatefulWidget {
  final Booking booking;
  const DriverNavigationScreen({super.key, required this.booking});

  @override
  State<DriverNavigationScreen> createState() => _DriverNavigationScreenState();
}

class _DriverNavigationScreenState extends State<DriverNavigationScreen> {
  final MapController _mapController = MapController();
  StreamSubscription<Position>? _positionSubscription;
  Position? _currentPosition;
  bool _isSharing = false;
  String? _error;
  String? _driverId;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    _driverId = await AuthService.getUserId();
    await _startSharing();
  }

  Future<void> _startSharing() async {
    setState(() => _error = null);

    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      setState(() => _error = 'Location services are turned off. Please enable GPS.');
      return;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        setState(() => _error = 'Location permission denied.');
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      setState(() => _error = 'Location permission permanently denied. Enable it in app settings.');
      return;
    }

    const settings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 5, 
    );

    _positionSubscription = Geolocator.getPositionStream(locationSettings: settings)
        .listen((position) {
      if (!mounted) return;
      setState(() {
        _currentPosition = position;
        _isSharing = true;
      });

      _mapController.move(LatLng(position.latitude, position.longitude), 16);

      if (_driverId != null) {
        TrackingService.postDriverLocation(
          driverId: _driverId!,
          bookingId: widget.booking.bookingId,
          lat: position.latitude,
          lng: position.longitude,
          heading: position.heading,
          speedKph: position.speed * 3.6, 
        );
      }
    });
  }

  void _stopSharing() {
    _positionSubscription?.cancel();
    setState(() => _isSharing = false);
  }

  @override
  void dispose() {
    _positionSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFF),
      body: SafeArea(
        child: _error != null
            ? _ErrorState(message: _error!, onRetry: _startSharing, onBack: () => Navigator.pop(context))
            : _currentPosition == null
                ? const Center(child: CircularProgressIndicator())
                : _buildMapView(),
      ),
    );
  }

  Widget _buildMapView() {
    final center = LatLng(_currentPosition!.latitude, _currentPosition!.longitude);

    return Stack(
      children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(initialCenter: center, initialZoom: 16),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.example.flutter_application_1',
            ),
            MarkerLayer(
              markers: [
                Marker(
                  point: center,
                  width: 40,
                  height: 40,
                  child: Transform.rotate(
                    angle: (_currentPosition!.heading) * (3.14159265 / 180),
                    child: const Icon(Icons.navigation_rounded, color: Color(0xFF00C853), size: 36),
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
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 14, offset: const Offset(0, 5))],
              ),
              child: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF071A4D), size: 18),
            ),
          ),
        ),
        Positioned(
          top: 16,
          right: 16,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: _isSharing ? const Color(0xFF00C853) : Colors.grey.shade400,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 12, offset: const Offset(0, 4))],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(_isSharing ? Icons.gps_fixed_rounded : Icons.gps_off_rounded, color: Colors.white, size: 14),
                const SizedBox(width: 6),
                Text(
                  _isSharing ? 'Sharing Live' : 'Paused',
                  style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: Container(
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
                Text(
                  'Booking ${widget.booking.bookingId}',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF6B7280)),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(Icons.radio_button_checked_rounded, color: Color(0xFF00C6FF), size: 16),
                    const SizedBox(width: 8),
                    Expanded(child: Text(widget.booking.pickupLocation, style: const TextStyle(fontSize: 13, color: Color(0xFF071A4D)))),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.location_on_rounded, color: Color(0xFF00C853), size: 16),
                    const SizedBox(width: 8),
                    Expanded(child: Text(widget.booking.dropLocation, style: const TextStyle(fontSize: 13, color: Color(0xFF071A4D)))),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isSharing ? _stopSharing : _startSharing,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _isSharing ? Colors.red.shade400 : const Color(0xFF00C853),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: Text(_isSharing ? 'Stop Sharing Location' : 'Resume Sharing'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  final VoidCallback onBack;

  const _ErrorState({required this.message, required this.onRetry, required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.location_off_rounded, size: 56, color: Colors.grey.shade300),
            const SizedBox(height: 16),
            Text(message, textAlign: TextAlign.center, style: TextStyle(fontSize: 15, color: Colors.grey.shade600)),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                OutlinedButton(onPressed: onBack, child: const Text('Go Back')),
                const SizedBox(width: 12),
                ElevatedButton(onPressed: onRetry, child: const Text('Retry')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}