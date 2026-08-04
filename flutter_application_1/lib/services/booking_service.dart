import 'dart:convert';
import 'package:http/http.dart' as http;
import 'api_config.dart';
import 'auth_service.dart';

class Booking {
  final String bookingId;
  final String? driverId;
  final String vehicleType;
  final String pickupLocation;
  final String dropLocation;
  final double? estimatedFare;
  final String status;
  final String paymentStatus;
  final String createdAt;
  final int? rating;

  Booking({
    required this.bookingId,
    this.driverId,
    required this.vehicleType,
    required this.pickupLocation,
    required this.dropLocation,
    this.estimatedFare,
    required this.status,
    required this.paymentStatus,
    required this.createdAt,
    this.rating,
  });

  factory Booking.fromJson(Map<String, dynamic> json) {
    return Booking(
      bookingId: json['booking_id'] ?? '',
      driverId: json['driver_id'],
      vehicleType: json['vehicle_type'] ?? 'unknown',
      pickupLocation: json['pickup_location'] ?? '',
      dropLocation: json['drop_location'] ?? '',
      estimatedFare: (json['estimated_fare'] as num?)?.toDouble(),
      status: json['status'] ?? 'pending',
      paymentStatus: json['payment_status'] ?? 'unpaid',
      createdAt: json['created_at'] ?? '',
      rating: json['rating'] as int?
    );
  }

  bool get isActive => !['delivered', 'completed', 'cancelled'].contains(status);
}

class BookingService {
  static Future<List<Booking>> getMyDriverBookings() async {
    final token = await AuthService.getToken();
    final driverId = await AuthService.getUserId();
    if (token == null || driverId == null) throw Exception('Not logged in');

    final url = Uri.parse('${ApiConfig.coreServiceBaseUrl}/bookings?driver_id=$driverId');
    final response = await http.get(url, headers: AuthService.authHeaders(token));

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final list = (data['bookings'] as List).map((b) => Booking.fromJson(b)).toList();
      return list;
    } else {
      throw Exception('Failed to load your orders');
    }
  }

  static Future<Map<String, dynamic>> createManualBooking({
    required String vehicleType,
    required String pickupLocation,
    required String dropLocation,
    required double estimatedFare,
  }) async {
    final token = await AuthService.getToken();
    if (token == null) throw Exception('Not logged in');

    final url = Uri.parse('${ApiConfig.coreServiceBaseUrl}/bookings');
    final response = await http.post(
      url,
      headers: AuthService.authHeaders(token),
      body: jsonEncode({
        'vehicle_type': vehicleType,
        'pickup_location': pickupLocation,
        'drop_location': dropLocation,
        'estimated_fare': estimatedFare,
        'source': 'manual_form',
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['booking'];
    } else {
      final error = jsonDecode(response.body);
      throw Exception(error['detail'] ?? 'Failed to create booking');
    }
  }

  static double estimateFare(String vehicleType) {
    switch (vehicleType) {
      case 'two_wheeler':
        return 100;
      case 'three_wheeler':
        return 300;
      case 'mini_truck':
        return 850;
      case 'large_truck':
        return 2500;
      default:
        return 500;
    }
  }

  
   static Future<Booking?> getMostRecentActiveBooking() async {
    final bookings = await getMyCustomerBookings();
    final active = bookings.where((b) => b.isActive).toList();
    if (active.isEmpty) return null;
    return active.first;
  }

  static Future<void> rateBooking(String bookingId, int rating, String? review) async {
    final token = await AuthService.getToken();
    if (token == null) throw Exception('Not logged in');

    final url = Uri.parse('${ApiConfig.coreServiceBaseUrl}/bookings/$bookingId/rate');
    final response = await http.post(
      url,
      headers: AuthService.authHeaders(token),
      body: jsonEncode({'rating': rating, 'review': review}),
    );

    if (response.statusCode != 200) {
      final error = jsonDecode(response.body);
      throw Exception(error['detail'] ?? 'Failed to submit rating');
    }
  }

  static Future<List<Booking>> getAvailableBookings() async {
    final token = await AuthService.getToken();
    if (token == null) throw Exception('Not logged in');

    final url = Uri.parse('${ApiConfig.coreServiceBaseUrl}/bookings?status=pending');
    final response = await http.get(url, headers: AuthService.authHeaders(token));

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final list = (data['bookings'] as List).map((b) => Booking.fromJson(b)).toList();
      return list;
    } else {
      throw Exception('Failed to load available orders');
    }
  }

  static Future<List<Booking>> getMyCustomerBookings() async {
    final token = await AuthService.getToken();
    final userId = await AuthService.getUserId();
    if (token == null || userId == null) throw Exception('Not logged in');

    final url = Uri.parse('${ApiConfig.coreServiceBaseUrl}/bookings?user_id=$userId');
    final response = await http.get(url, headers: AuthService.authHeaders(token));

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final list = (data['bookings'] as List).map((b) => Booking.fromJson(b)).toList();
      return list;
    } else {
      throw Exception('Failed to load your bookings');
    }
  }

  static Future<Booking> assignDriverToBooking(String bookingId) async {
    final token = await AuthService.getToken();
    final driverId = await AuthService.getUserId();
    if (token == null || driverId == null) throw Exception('Not logged in');

    final url = Uri.parse('${ApiConfig.coreServiceBaseUrl}/bookings/$bookingId/assign-driver');
    final response = await http.post(
      url,
      headers: AuthService.authHeaders(token),
      body: jsonEncode({'driver_id': driverId}),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return Booking.fromJson(data['booking']);
    } else {
      final error = jsonDecode(response.body);
      throw Exception(error['detail'] ?? 'Failed to accept order');
    }
  }

  static Future<void> markBookingPaid(String bookingId) async {
    final url = Uri.parse(
      '${ApiConfig.coreServiceBaseUrl}/bookings/$bookingId/payment-status?payment_status=paid',
    );
    final response = await http.patch(url);

    if (response.statusCode != 200) {
      throw Exception('Failed to update booking payment status');
    }
  }
}