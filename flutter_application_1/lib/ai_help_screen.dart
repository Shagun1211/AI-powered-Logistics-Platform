import 'package:flutter/material.dart';
import 'order_screen.dart';
import 'earning_screen.dart';
import 'services/ai_service.dart';
import 'services/payment_service.dart';
import 'services/booking_service.dart';
import 'services/auth_service.dart';

class ChatMessage {
  final String text;
  final bool isBot;
  const ChatMessage({required this.text, required this.isBot});
}

class AiHelpScreen extends StatefulWidget {
  const AiHelpScreen({super.key});

  @override
  State<AiHelpScreen> createState() => _AiHelpScreenState();
}

class _AiHelpScreenState extends State<AiHelpScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isSending = false;
  bool _isPaying = false;
  String _role = 'driver'; 

  final List<ChatMessage> _messages = [
    const ChatMessage(
      text: "Hi! I'm your AI logistics assistant. Tell me what you need to "
          "send, where from, and where to \u2014 I'll take care of the rest.",
      isBot: true,
    ),
  ];

  final List<AiChatMessage> _history = [];

  Map<String, dynamic>? _pendingBooking;

  @override
  void initState() {
    super.initState();
    _loadRole();
  }

  Future<void> _loadRole() async {
    final role = await AuthService.getUserRole();
    if (!mounted) return;
    setState(() => _role = role ?? 'driver');
  }

  Future<void> _sendMessage(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || _isSending) return;

    setState(() {
      _messages.add(ChatMessage(text: trimmed, isBot: false));
      _isSending = true;
    });
    _controller.clear();
    _scrollToBottom();

    _history.add(AiChatMessage(role: 'user', content: trimmed));

    try {
      final response = await AiService.sendMessage(trimmed, _history);
      _history.add(AiChatMessage(role: 'assistant', content: response.message));

      if (!mounted) return;
      setState(() {
        _messages.add(ChatMessage(text: response.message, isBot: true));
        if (response.readyToBook && response.booking != null) {
          _pendingBooking = response.booking;
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _messages.add(const ChatMessage(
          text: "Sorry, I couldn't reach the assistant right now. Please try again.",
          isBot: true,
        ));
      });
    } finally {
      if (mounted) setState(() => _isSending = false);
      _scrollToBottom();
    }
  }

  Future<void> _handlePayOnline() async {
    if (_pendingBooking == null) return;
    setState(() => _isPaying = true);

    try {
      final bookingId = _pendingBooking!['booking_id'];
      final fare = (_pendingBooking!['estimated_fare'] as num?)?.toDouble() ?? 500.0;
      final userId = await AuthService.getUserId();
      final driverId = _pendingBooking!['driver_id'] ?? 'pending_assignment';

      final orderId = await PaymentService.createOrder(
        userId: userId!,
        bookingId: bookingId,
        amount: fare,
      );

      await PaymentService.verifyPayment(
        userId: userId,
        bookingId: bookingId,
        driverId: driverId,
        amount: fare,
        orderId: orderId,
      );

      await BookingService.markBookingPaid(bookingId);

      if (!mounted) return;
      setState(() {
        _messages.add(const ChatMessage(
          text: "✅ Payment successful! A driver will be assigned to your order shortly.",
          isBot: true,
        ));
        _pendingBooking = null;
      });
      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Payment failed: ${e.toString().replaceAll("Exception: ", "")}')),
      );
    } finally {
      if (mounted) setState(() => _isPaying = false);
    }
  }

  Future<void> _handleCashOnDelivery() async {
    if (_pendingBooking == null) return;

    setState(() {
      _messages.add(const ChatMessage(
        text: "✅ Got it! You'll pay in cash when your order is delivered. "
            "A driver will be assigned shortly.",
        isBot: true,
      ));
      _pendingBooking = null;
    });
    _scrollToBottom();
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFF),
      body: SafeArea(
        child: Column(
          children: [
            const _AiHelpTopBar(),
            Expanded(
              child: ListView(
                controller: _scrollController,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                children: [
                  const _QuickActionsRow(),
                  const SizedBox(height: 16),
                  ..._messages.map((m) => _ChatBubble(message: m)),
                  if (_isSending) const _TypingIndicator(),
                  if (_pendingBooking != null)
                    _ConfirmPayCard(
                      booking: _pendingBooking!,
                      isPaying: _isPaying,
                      onPayOnline: _handlePayOnline,
                      onCashOnDelivery: _handleCashOnDelivery,
                    ),
                ],
              ),
            ),
            _MessageInputBar(
              controller: _controller,
              onSend: () => _sendMessage(_controller.text),
              enabled: !_isSending,
            ),
          ],
        ),
      ),
      bottomNavigationBar: _role == 'customer'
          ? const _CustomerBottomNav()
          : const _DriverBottomNav(currentIndex: 2),
    );
  }
}

class _ConfirmPayCard extends StatelessWidget {
  final Map<String, dynamic> booking;
  final bool isPaying;
  final VoidCallback onPayOnline;
  final VoidCallback onCashOnDelivery;

  const _ConfirmPayCard({
    required this.booking,
    required this.isPaying,
    required this.onPayOnline,
    required this.onCashOnDelivery,
  });

  @override
  Widget build(BuildContext context) {
    final fare = (booking['estimated_fare'] as num?)?.toDouble() ?? 0.0;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF071A4D),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF071A4D).withValues(alpha: 0.25),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Ready to confirm your booking',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
          ),
          const SizedBox(height: 4),
          Text(
            'Booking ID: ${booking['booking_id']}',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 12),
          ),
          const SizedBox(height: 12),
          Text(
            '\u20B9${fare.toStringAsFixed(0)}',
            style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: isPaying ? null : onPayOnline,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00C853),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: isPaying
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : const Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.payment_rounded, size: 18),
                            SizedBox(height: 2),
                            Text('Pay Online', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                          ],
                        ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  onPressed: isPaying ? null : onCashOnDelivery,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white, width: 1.2),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.local_atm_rounded, size: 18),
                      SizedBox(height: 2),
                      Text('Cash on Delivery', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AiHelpTopBar extends StatelessWidget {
  const _AiHelpTopBar();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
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
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 14,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: const Icon(
                Icons.arrow_back_ios_new_rounded,
                color: Color(0xFF071A4D),
                size: 18,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Container(
            height: 42,
            width: 42,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF183B9B), Color(0xFF00C6FF), Color(0xFF00E38C)],
              ),
            ),
            child: const Icon(Icons.smart_toy_rounded, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 12),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'AI Help',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF071A4D)),
              ),
              Text(
                'Book a delivery instantly',
                style: TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickActionsRow extends StatelessWidget {
  const _QuickActionsRow();

  @override
  Widget build(BuildContext context) {
    const actions = ['Send a package', 'Home shifting', 'Track my order', 'Talk to support'];

    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: actions.length,
        separatorBuilder: (context, index) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFE5E9F5)),
            ),
            child: Text(actions[index], style: const TextStyle(fontSize: 13, color: Color(0xFF071A4D))),
          );
        },
      ),
    );
  }
}

class _ChatBubble extends StatelessWidget {
  final ChatMessage message;
  const _ChatBubble({required this.message});

  @override
  Widget build(BuildContext context) {
    final isBot = message.isBot;

    return Align(
      alignment: isBot ? Alignment.centerLeft : Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.72),
        decoration: BoxDecoration(
          color: isBot ? Colors.white : const Color(0xFF00C853),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(isBot ? 4 : 18),
            bottomRight: Radius.circular(isBot ? 18 : 4),
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF071A4D).withValues(alpha: 0.06),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Text(
          message.text,
          style: TextStyle(fontSize: 14, color: isBot ? const Color(0xFF071A4D) : Colors.white, height: 1.3),
        ),
      ),
    );
  }
}

class _TypingIndicator extends StatelessWidget {
  const _TypingIndicator();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(color: const Color(0xFF071A4D).withValues(alpha: 0.06), blurRadius: 12, offset: const Offset(0, 4)),
          ],
        ),
        child: const SizedBox(
          width: 20,
          height: 12,
          child: Center(
            child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
          ),
        ),
      ),
    );
  }
}

class _MessageInputBar extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onSend;
  final bool enabled;

  const _MessageInputBar({required this.controller, required this.onSend, required this.enabled});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 16, offset: const Offset(0, -4)),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(color: const Color(0xFFF2F5FC), borderRadius: BorderRadius.circular(24)),
              child: TextField(
                controller: controller,
                enabled: enabled,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => onSend(),
                decoration: const InputDecoration(
                  hintText: 'Type your question...',
                  hintStyle: TextStyle(color: Color(0xFF9CA3AF), fontSize: 14),
                  border: InputBorder.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: enabled ? onSend : null,
            child: Container(
              height: 46,
              width: 46,
              decoration: BoxDecoration(color: enabled ? const Color(0xFF00C853) : Colors.grey.shade300, shape: BoxShape.circle),
              child: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
            ),
          ),
        ],
      ),
    );
  }
}

class _DriverBottomNav extends StatelessWidget {
  final int currentIndex;
  const _DriverBottomNav({required this.currentIndex});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 20, offset: const Offset(0, -4))],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _NavItem(icon: Icons.home_rounded, label: 'Home', isActive: currentIndex == 0, onTap: () => Navigator.pop(context)),
              _NavItem(
                icon: Icons.inventory_2_rounded,
                label: 'Orders',
                isActive: currentIndex == 1,
                onTap: () {
                  Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const OrderScreen()));
                },
              ),
              _NavItem(icon: Icons.smart_toy_outlined, label: 'AI Help', isActive: currentIndex == 2, onTap: () {}),
              _NavItem(
                icon: Icons.bar_chart_rounded,
                label: 'Earnings',
                isActive: currentIndex == 3,
                onTap: () {
                  Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const EarningScreen()));
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CustomerBottomNav extends StatelessWidget {
  const _CustomerBottomNav();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 20, offset: const Offset(0, -4))],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _NavItem(icon: Icons.home_rounded, label: 'Home', isActive: true, onTap: () => Navigator.pop(context)),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _NavItem({required this.icon, required this.label, required this.isActive, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = isActive ? const Color(0xFF00A34E) : const Color(0xFF9CA3AF);

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 3),
          Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: isActive ? FontWeight.bold : FontWeight.normal)),
        ],
      ),
    );
  }
}