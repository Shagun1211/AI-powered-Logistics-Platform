import 'package:flutter/material.dart';

class LiveOrderRequestScreen extends StatefulWidget {
  const LiveOrderRequestScreen({super.key});

  @override
  State<LiveOrderRequestScreen> createState() => _LiveOrderRequestScreenState();
}

class _LiveOrderRequestScreenState extends State<LiveOrderRequestScreen> {
  bool _accepted = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEFF3F8),
      body: SafeArea(
        child: Stack(
          children: [
            const Positioned.fill(child: _RouteMapPlaceholder()),
            Positioned(
              top: 8,
              left: 20,
              right: 20,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Live Order Request',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF071A4D),
                    ),
                  ),
                  Container(
                    height: 40,
                    width: 40,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.person_outline_rounded,
                      color: Color(0xFF071A4D),
                      size: 20,
                    ),
                  ),
                ],
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: _OrderDetailsCard(
                accepted: _accepted,
                onAccepted: () => setState(() => _accepted = true),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RouteMapPlaceholder extends StatelessWidget {
  const _RouteMapPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFEFF3F8),
      child: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: _RoutePainter())),
          Positioned(
            left: 60,
            top: 340,
            child: _MapMarker(
              icon: Icons.inventory_2_rounded,
              color: const Color(0xFF00C853),
            ),
          ),
          Positioned(
            right: 70,
            top: 190,
            child: _MapMarker(
              icon: Icons.location_city_rounded,
              color: const Color(0xFF071A4D),
            ),
          ),
          Positioned(
            top: 300,
            right: 20,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.auto_awesome_rounded,
                    color: Color(0xFF00C853),
                    size: 16,
                  ),
                  SizedBox(width: 6),
                  Text(
                    'AI Optimized Route',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF071A4D),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MapMarker extends StatelessWidget {
  final IconData icon;
  final Color color;
  const _MapMarker({required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 42,
      width: 42,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.4),
            blurRadius: 14,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Icon(icon, color: Colors.white, size: 20),
    );
  }
}

class _RoutePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    path.moveTo(81, 361);
    path.quadraticBezierTo(150, 361, 170, 300);
    path.quadraticBezierTo(190, 240, 260, 235);
    path.quadraticBezierTo(300, 232, size.width - 91, 211);

    final paint = Paint()
      ..color = const Color(0xFF00C853)
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _OrderDetailsCard extends StatelessWidget {
  final bool accepted;
  final VoidCallback onAccepted;

  const _OrderDetailsCard({required this.accepted, required this.onAccepted});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 14, 24, 24),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(28),
          topRight: Radius.circular(28),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              height: 4,
              width: 44,
              decoration: BoxDecoration(
                color: const Color(0xFFE5E9F5),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            '\u20B9245',
            style: TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.bold,
              color: Color(0xFF00A34E),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Text(
                'Estimated Time: ',
                style: TextStyle(fontSize: 13, color: Color(0xFF6B7280)),
              ),
              const Text(
                '28 mins',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF071A4D),
                ),
              ),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 10),
                height: 12,
                width: 1,
                color: const Color(0xFFE5E9F5),
              ),
              const Text(
                'Distance: ',
                style: TextStyle(fontSize: 13, color: Color(0xFF6B7280)),
              ),
              const Text(
                '6.2 km',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF071A4D),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const _AddressRow(
            icon: Icons.inventory_2_rounded,
            iconColor: Color(0xFF00C853),
            label: 'Pickup',
            address: 'Now Mandow Road Street, Barnahare, Shamaitsan',
          ),
          const SizedBox(height: 14),
          const _AddressRow(
            icon: Icons.location_city_rounded,
            iconColor: Color(0xFF071A4D),
            label: 'Drop-off',
            address: 'Now Mandaw Road Street, Barnahare, Shamaltaon',
          ),
          const SizedBox(height: 24),
          accepted
              ? const _AcceptedBanner()
              : _SwipeToAccept(onAccepted: onAccepted),
        ],
      ),
    );
  }
}

class _AddressRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String address;

  const _AddressRow({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.address,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 30,
          width: 30,
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: iconColor, size: 16),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: '$label: ',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: Color(0xFF071A4D),
                  ),
                ),
                TextSpan(
                  text: address,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFF071A4D),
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

class _AcceptedBanner extends StatelessWidget {
  const _AcceptedBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 58,
      width: double.infinity,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: const Color(0xFF00C853),
        borderRadius: BorderRadius.circular(29),
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.check_circle_rounded, color: Colors.white, size: 22),
          SizedBox(width: 10),
          Text(
            'Order Accepted',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }
}

class _SwipeToAccept extends StatefulWidget {
  final VoidCallback onAccepted;
  const _SwipeToAccept({required this.onAccepted});

  @override
  State<_SwipeToAccept> createState() => _SwipeToAcceptState();
}

class _SwipeToAcceptState extends State<_SwipeToAccept> {
  double _dragPosition = 0;
  bool _isCompleting = false;

  static const double _thumbSize = 50;
  static const double _trackHeight = 58;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxDrag = constraints.maxWidth - _thumbSize - 8;

        return Container(
          height: _trackHeight,
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(29),
            gradient: const LinearGradient(
              colors: [Color(0xFF183B9B), Color(0xFF00C6FF), Color(0xFF00E38C)],
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              const Text(
                'Swipe to Accept',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                ),
              ),
              AnimatedPositioned(
                duration: _isCompleting
                    ? const Duration(milliseconds: 250)
                    : Duration.zero,
                left: 4 + _dragPosition,
                child: GestureDetector(
                  onHorizontalDragUpdate: (details) {
                    setState(() {
                      _isCompleting = false;
                      _dragPosition = (_dragPosition + details.delta.dx).clamp(
                        0,
                        maxDrag,
                      );
                    });
                  },
                  onHorizontalDragEnd: (details) {
                    if (_dragPosition >= maxDrag * 0.85) {
                      setState(() {
                        _isCompleting = true;
                        _dragPosition = maxDrag;
                      });
                      widget.onAccepted();
                    } else {
                      setState(() {
                        _isCompleting = true;
                        _dragPosition = 0;
                      });
                    }
                  },
                  child: Container(
                    height: _thumbSize,
                    width: _thumbSize,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.keyboard_double_arrow_right_rounded,
                      color: Color(0xFF071A4D),
                      size: 26,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
