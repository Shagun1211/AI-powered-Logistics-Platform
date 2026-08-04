import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'api_config.dart';

class TrackedLocation {
  final double lat;
  final double lng;
  final double heading;
  final double speedKph;
  final String? emittedAt;
  final EtaInfo? eta;

  TrackedLocation({
    required this.lat,
    required this.lng,
    required this.heading,
    required this.speedKph,
    this.emittedAt,
    this.eta,
  });

  factory TrackedLocation.fromJson(Map<String, dynamic> json) {
    return TrackedLocation(
      lat: (json['lat'] as num).toDouble(),
      lng: (json['lng'] as num).toDouble(),
      heading: (json['heading'] as num?)?.toDouble() ?? 0.0,
      speedKph: (json['speedKph'] as num?)?.toDouble() ?? 0.0,
      emittedAt: json['emittedAt'],
      eta: json['eta'] != null ? EtaInfo.fromJson(json['eta']) : null,
    );
  }
}

class EtaInfo {
  final int etaSeconds;
  final double? remainingDistanceMeters;
  final double? averageSpeedKph;
  final double? confidence;

  EtaInfo({
    required this.etaSeconds,
    this.remainingDistanceMeters,
    this.averageSpeedKph,
    this.confidence,
  });

  factory EtaInfo.fromJson(Map<String, dynamic> json) {
    return EtaInfo(
      etaSeconds: json['etaSeconds'] ?? 0,
      remainingDistanceMeters: (json['remainingDistanceMeters'] as num?)?.toDouble(),
      averageSpeedKph: (json['averageSpeedKph'] as num?)?.toDouble(),
      confidence: (json['confidence'] as num?)?.toDouble(),
    );
  }

  String get formattedEta {
    final minutes = (etaSeconds / 60).floor();
    if (minutes < 1) return 'Arriving now';
    if (minutes < 60) return '$minutes min';
    final hours = (minutes / 60).floor();
    return '${hours}h ${minutes % 60}m';
  }

  String get formattedDistance {
    if (remainingDistanceMeters == null) return '\u2014';
    if (remainingDistanceMeters! >= 1000) {
      return '${(remainingDistanceMeters! / 1000).toStringAsFixed(1)} km';
    }
    return '${remainingDistanceMeters!.round()} m';
  }
}

class TrackingService {
  static IO.Socket? _socket;

  
  static Future<TrackedLocation?> getLatestLocation(String bookingId) async {
    final url = Uri.parse('${ApiConfig.trackingServiceBaseUrl}/api/tracking/$bookingId');
    final response = await http.get(url);

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return TrackedLocation.fromJson(data['location']);
    }
    return null; 
  }
  
  static Future<void> postDriverLocation({
    required String driverId,
    required String bookingId,
    required double lat,
    required double lng,
    required double heading,
    required double speedKph,
  }) async {
    final url = Uri.parse('${ApiConfig.trackingServiceBaseUrl}/api/drivers/$driverId/locations');

    await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'routeId': 'live-$bookingId',
        'vehicleId': driverId,
        'bookingId': bookingId,
        'lat': lat,
        'lng': lng,
        'heading': heading,
        'speedKph': speedKph,
        'source': 'driver-app',
        'emittedAt': DateTime.now().toIso8601String(),
      }),
    );
  }


  static void connectAndSubscribe({
    required String bookingId,
    required void Function(TrackedLocation) onLocationUpdate,
  }) {
    _socket = IO.io(
      ApiConfig.trackingServiceBaseUrl,
      IO.OptionBuilder()
          .setTransports(['websocket'])
          .disableAutoConnect()
          .build(),
    );

    _socket!.connect();

    _socket!.onConnect((_) {
      _socket!.emit('subscribe:booking', bookingId);
    });

    _socket!.on('location:update', (data) {
      try {
        final location = TrackedLocation.fromJson(Map<String, dynamic>.from(data));
        onLocationUpdate(location);
      } catch (_) {
        
      }
    });
  }

  static void disconnect() {
    _socket?.disconnect();
    _socket?.dispose();
    _socket = null;
  }
}