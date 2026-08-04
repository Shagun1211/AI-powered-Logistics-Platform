import 'package:flutter/material.dart';
import 'services/booking_service.dart';
import 'services/payment_service.dart';
import 'services/auth_service.dart';

class CustomerManualBookingScreen extends StatefulWidget {
  const CustomerManualBookingScreen({super.key});

  @override
  State<CustomerManualBookingScreen> createState() => _CustomerManualBookingScreenState();
}

class _CustomerManualBookingScreenState extends State<CustomerManualBookingScreen> {
  final _pickupController = TextEditingController();
  final _dropController = TextEditingController();
  String _selectedVehicle = 'two_wheeler';
  bool _isCreating = false;
  bool _isPaying = false;
  Map<String, dynamic>? _createdBooking;

  final List<_VehicleOption> _vehicles = const [
    _VehicleOption('two_wheeler', 'Two Wheeler', 'Up to 10kg', Icons.two_wheeler_rounded),
    _VehicleOption('three_wheeler', 'Three Wheeler', 'Up to 300kg', Icons.electric_rickshaw_rounded),
    _VehicleOption('mini_truck', 'Mini Truck', 'Up to 1500kg', Icons.local_shipping_outlined),
    _VehicleOption('large_truck', 'Large Truck', 'Up to 5000kg', Icons.fire_truck_rounded),
  ];

  @override
  void dispose() {
    _pickupController.dispose();
    _dropController.dispose();
    super.dispose();
  }

  double get _estimatedFare => BookingService.estimateFare(_selectedVehicle);

  Future<void> _createBooking() async {
    final pickup = _pickupController.text.trim();
    final drop = _dropController.text.trim();

    if (pickup.isEmpty || drop.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter both pickup and drop locations')),
      );
      return;
    }

    setState(() => _isCreating = true);

    try {
      final booking = await BookingService.createManualBooking(
        vehicleType: _selectedVehicle,
        pickupLocation: pickup,
        dropLocation: drop,
        estimatedFare: _estimatedFare,
      );
      if (!mounted) return;
      setState(() => _createdBooking = booking);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceAll('Exception: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _isCreating = false);
    }
  }

  Future<void> _payOnline() async {
    if (_createdBooking == null) return;
    setState(() => _isPaying = true);

    try {
      final bookingId = _createdBooking!['booking_id'];
      final fare = (_createdBooking!['estimated_fare'] as num?)?.toDouble() ?? _estimatedFare;
      final userId = await AuthService.getUserId();

      final orderId = await PaymentService.createOrder(
        userId: userId!,
        bookingId: bookingId,
        amount: fare,
      );

      await PaymentService.verifyPayment(
        userId: userId,
        bookingId: bookingId,
        driverId: 'pending_assignment',
        amount: fare,
        orderId: orderId,
      );

      await BookingService.markBookingPaid(bookingId);

      if (!mounted) return;
      _showSuccessAndExit('Payment successful! A driver will be assigned shortly.');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Payment failed: ${e.toString().replaceAll("Exception: ", "")}')),
      );
    } finally {
      if (mounted) setState(() => _isPaying = false);
    }
  }

  void _payWithCash() {
    _showSuccessAndExit("You'll pay in cash on delivery. A driver will be assigned shortly.");
  }

  void _showSuccessAndExit(String message) {
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFF),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      height: 42,
                      width: 42,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 14, offset: const Offset(0, 5)),
                        ],
                      ),
                      child: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF071A4D), size: 18),
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Text(
                    'Book a Delivery',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF071A4D)),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Choose vehicle type',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF071A4D)),
                    ),
                    const SizedBox(height: 12),
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 1.4,
                      children: _vehicles.map((v) {
                        final isSelected = v.id == _selectedVehicle;
                        return GestureDetector(
                          onTap: () => setState(() => _selectedVehicle = v.id),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: isSelected ? const Color(0xFF071A4D) : Colors.white,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: isSelected ? const Color(0xFF071A4D) : const Color(0xFFE5E9F5),
                                width: 1.4,
                              ),
                              boxShadow: [
                                BoxShadow(color: const Color(0xFF071A4D).withValues(alpha: 0.06), blurRadius: 12, offset: const Offset(0, 4)),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(v.icon, color: isSelected ? Colors.white : const Color(0xFF071A4D), size: 26),
                                const Spacer(),
                                Text(
                                  v.label,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                    color: isSelected ? Colors.white : const Color(0xFF071A4D),
                                  ),
                                ),
                                Text(
                                  v.capacity,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: isSelected ? Colors.white.withValues(alpha: 0.7) : const Color(0xFF9CA3AF),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Pickup & Drop',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF071A4D)),
                    ),
                    const SizedBox(height: 12),
                    _LocationField(
                      icon: Icons.radio_button_checked_rounded,
                      iconColor: const Color(0xFF00C6FF),
                      hint: 'Pickup location',
                      controller: _pickupController,
                    ),
                    const SizedBox(height: 12),
                    _LocationField(
                      icon: Icons.location_on_rounded,
                      iconColor: const Color(0xFF00C853),
                      hint: 'Drop location',
                      controller: _dropController,
                    ),
                    const SizedBox(height: 24),
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE3F9EC),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Estimated fare', style: TextStyle(fontSize: 14, color: Color(0xFF071A4D))),
                          Text(
                            '\u20B9${_estimatedFare.toStringAsFixed(0)}',
                            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF00A34E)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    if (_createdBooking == null)
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _isCreating ? null : _createBooking,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF00C853),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          ),
                          child: _isCreating
                              ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                              : const Text('Continue to Book', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                        ),
                      )
                    else
                      Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: _isPaying ? null : _payOnline,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF00C853),
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(vertical: 16),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                  ),
                                  child: _isPaying
                                      ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                      : const Text('Pay Online'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: _isPaying ? null : _payWithCash,
                                  style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
                                  child: const Text('Cash on Delivery'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VehicleOption {
  final String id;
  final String label;
  final String capacity;
  final IconData icon;
  const _VehicleOption(this.id, this.label, this.capacity, this.icon);
}

class _LocationField extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String hint;
  final TextEditingController controller;

  const _LocationField({required this.icon, required this.iconColor, required this.hint, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(color: const Color(0xFF071A4D).withValues(alpha: 0.06), blurRadius: 12, offset: const Offset(0, 4)),
        ],
      ),
      child: Row(
        children: [
          Icon(icon, color: iconColor, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: controller,
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 14),
                border: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }
}