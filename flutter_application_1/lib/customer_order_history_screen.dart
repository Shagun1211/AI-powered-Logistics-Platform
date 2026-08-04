import 'package:flutter/material.dart';
import 'services/booking_service.dart';

class CustomerOrderHistoryScreen extends StatefulWidget {
  const CustomerOrderHistoryScreen({super.key});

  @override
  State<CustomerOrderHistoryScreen> createState() => _CustomerOrderHistoryScreenState();
}

class _CustomerOrderHistoryScreenState extends State<CustomerOrderHistoryScreen> {
  bool _isLoading = true;
  String? _error;
  List<Booking> _bookings = [];

  @override
  void initState() {
    super.initState();
    _loadBookings();
  }

  Future<void> _loadBookings() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final bookings = await BookingService.getMyCustomerBookings();
      if (!mounted) return;
      setState(() {
        _bookings = bookings;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceAll('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFF),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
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
                    'Order History',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF071A4D)),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: _loadBookings,
                    icon: const Icon(Icons.refresh_rounded, color: Color(0xFF071A4D)),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? _ErrorState(message: _error!, onRetry: _loadBookings)
                      : _bookings.isEmpty
                          ? const _EmptyState()
                          : ListView.builder(
                              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                              itemCount: _bookings.length,
                              itemBuilder: (context, index) {
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 14),
                                  child: _BookingCard(
                                    booking: _bookings[index],
                                    onRated: _loadBookings,
                                  ),
                                );
                              },
                            ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BookingCard extends StatefulWidget {
  final Booking booking;
  final VoidCallback onRated;
  const _BookingCard({required this.booking, required this.onRated});

  @override
  State<_BookingCard> createState() => _BookingCardState();
}

class _BookingCardState extends State<_BookingCard> {
  bool _isSubmitting = false;

  Future<void> _showRatingDialog() async {
    int selectedStars = 5;
    final reviewController = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Rate your delivery'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (index) {
                  final starValue = index + 1;
                  return IconButton(
                    onPressed: () => setDialogState(() => selectedStars = starValue),
                    icon: Icon(
                      starValue <= selectedStars ? Icons.star_rounded : Icons.star_border_rounded,
                      color: const Color(0xFFFFA000),
                      size: 32,
                    ),
                  );
                }),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: reviewController,
                maxLines: 2,
                decoration: const InputDecoration(
                  hintText: 'Leave a review (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
            ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('Submit')),
          ],
        ),
      ),
    );

    if (confirmed != true) return;

    setState(() => _isSubmitting = true);
    try {
      await BookingService.rateBooking(
        widget.booking.bookingId,
        selectedStars,
        reviewController.text.trim().isEmpty ? null : reviewController.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Thanks for your feedback!')),
      );
      widget.onRated();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceAll('Exception: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final booking = widget.booking;
    final canRate = ['delivered', 'completed'].contains(booking.status) && booking.rating == null;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: const Color(0xFF071A4D).withValues(alpha: 0.06), blurRadius: 16, offset: const Offset(0, 6)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                booking.bookingId,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF6B7280)),
              ),
              _StatusChip(status: booking.status),
            ],
          ),
          const SizedBox(height: 12),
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
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.local_shipping_outlined, size: 14, color: Colors.grey.shade500),
                  const SizedBox(width: 4),
                  Text(
                    booking.vehicleType.replaceAll('_', ' '),
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                  ),
                  const SizedBox(width: 12),
                  Icon(
                    booking.paymentStatus == 'paid' ? Icons.check_circle_outline_rounded : Icons.local_atm_rounded,
                    size: 14,
                    color: Colors.grey.shade500,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    booking.paymentStatus == 'cod' ? 'Cash on delivery' : booking.paymentStatus,
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                  ),
                ],
              ),
              Text(
                booking.estimatedFare != null ? '\u20B9${booking.estimatedFare!.toStringAsFixed(0)}' : '\u2014',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF071A4D)),
              ),
            ],
          ),
          if (booking.rating != null) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                ...List.generate(5, (i) => Icon(
                      i < booking.rating! ? Icons.star_rounded : Icons.star_border_rounded,
                      color: const Color(0xFFFFA000),
                      size: 16,
                    )),
                const SizedBox(width: 6),
                const Text('You rated this delivery', style: TextStyle(fontSize: 12, color: Color(0xFF9CA3AF))),
              ],
            ),
          ] else if (canRate) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: _isSubmitting ? null : _showRatingDialog,
                child: _isSubmitting
                    ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('Rate this delivery'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String status;
  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final isDone = ['delivered', 'completed'].contains(status);
    final isCancelled = status == 'cancelled';
    final bgColor = isDone
        ? const Color(0xFFE3F9EC)
        : isCancelled
            ? const Color(0xFFFDEAEA)
            : const Color(0xFFFFF6E0);
    final textColor = isDone
        ? const Color(0xFF00A34E)
        : isCancelled
            ? const Color(0xFFE24B4A)
            : const Color(0xFFB27A0B);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(14)),
      child: Text(
        status.replaceAll('_', ' ').toUpperCase(),
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: textColor),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.receipt_long_outlined, size: 48, color: Colors.grey.shade300),
          const SizedBox(height: 12),
          Text('No orders yet', style: TextStyle(color: Colors.grey.shade500, fontSize: 14)),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.error_outline_rounded, size: 48, color: Colors.red.shade300),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Text(message, textAlign: TextAlign.center, style: TextStyle(color: Colors.grey.shade600, fontSize: 14)),
          ),
          const SizedBox(height: 16),
          ElevatedButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}