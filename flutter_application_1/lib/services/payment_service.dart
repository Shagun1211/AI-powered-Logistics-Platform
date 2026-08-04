import 'dart:convert';
import 'package:http/http.dart' as http;
import 'api_config.dart';

class PaymentService {
  
  static Future<String> createOrder({
    required String userId,
    required String bookingId,
    required double amount,
  }) async {
    final url = Uri.parse('${ApiConfig.paymentServiceBaseUrl}/payment/create-order');

    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'user_id': userId,
        'booking_id': bookingId,
        'amount': amount,
        'currency': 'INR',
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['order_id'];
    } else {
      throw Exception('Could not create payment order');
    }
  }

  
  static Future<Map<String, dynamic>> verifyPayment({
    required String userId,
    required String bookingId,
    required String driverId,
    required double amount,
    required String orderId,
  }) async {
    final url = Uri.parse('${ApiConfig.paymentServiceBaseUrl}/payment/verify-payment');

    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'user_id': userId,
        'booking_id': bookingId,
        'driver_id': driverId,
        'amount': amount,
        'razorpay_order_id': orderId,
        'razorpay_payment_id': 'pay_test_${DateTime.now().millisecondsSinceEpoch}',
        'razorpay_signature': 'test_signature',
      }),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      final error = jsonDecode(response.body);
      throw Exception(error['detail'] ?? 'Payment verification failed');
    }
  }
}