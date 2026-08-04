import 'package:flutter/material.dart';
import 'ai_help_screen.dart';
import 'customer_order_history_screen.dart';
import 'customer_tracking_screen.dart';
import 'customer_manual_booking_screen.dart';

class CustomerHomeScreen extends StatelessWidget {
  final String userName;
  const CustomerHomeScreen({super.key, this.userName = 'Customer'});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFF),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 24),
              Text(
                'Hi, $userName!',
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF071A4D),
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Where would you like to send something?',
                style: TextStyle(fontSize: 15, color: Color(0xFF6B7280)),
              ),
              const SizedBox(height: 32),
              _CustomerActionCard(
                icon: Icons.smart_toy_rounded,
                iconBg: const Color(0xFFE3F9EC),
                iconColor: const Color(0xFF00C853),
                title: 'Book a Delivery',
                subtitle: 'Chat with AI or fill a quick form',
                onTap: () {
                  showModalBottomSheet(
                    context: context,
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                    ),
                    builder: (context) => SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'How would you like to book?',
                              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xFF071A4D)),
                            ),
                            const SizedBox(height: 16),
                            ListTile(
                              leading: const Icon(Icons.smart_toy_rounded, color: Color(0xFF00C853)),
                              title: const Text('Chat with AI Assistant'),
                              subtitle: const Text('Fastest way \u2014 just describe what you need'),
                              onTap: () {
                                Navigator.pop(context);
                                Navigator.push(context, MaterialPageRoute(builder: (context) => const AiHelpScreen()));
                              },
                            ),
                            ListTile(
                              leading: const Icon(Icons.edit_note_rounded, color: Color(0xFF0284C7)),
                              title: const Text('Fill Booking Form'),
                              subtitle: const Text('Choose vehicle, enter details manually'),
                              onTap: () {
                                Navigator.pop(context);
                                Navigator.push(context, MaterialPageRoute(builder: (context) => const CustomerManualBookingScreen()));
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              _CustomerActionCard(
                icon: Icons.map_rounded,
                iconBg: const Color(0xFFE0F2FE),
                iconColor: const Color(0xFF0284C7),
                title: 'Track My Order',
                subtitle: 'See where your delivery is right now',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const CustomerTrackingScreen()),
                  );
                },
              ),
              const SizedBox(height: 16),
              _CustomerActionCard(
                icon: Icons.receipt_long_rounded,
                iconBg: const Color(0xFFFFF6E0),
                iconColor: const Color(0xFFFFA000),
                title: 'Order History',
                subtitle: 'View your past deliveries and invoices',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const CustomerOrderHistoryScreen()),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CustomerActionCard extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _CustomerActionCard({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF071A4D).withValues(alpha: 0.06),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              height: 52,
              width: 52,
              decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
              child: Icon(icon, color: iconColor, size: 26),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Color(0xFF071A4D),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(fontSize: 12, color: Color(0xFF9CA3AF)),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: Colors.grey.shade400, size: 22),
          ],
        ),
      ),
    );
  }
}