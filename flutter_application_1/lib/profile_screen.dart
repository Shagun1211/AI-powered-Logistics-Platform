import 'package:flutter/material.dart';
import 'ai_help_screen.dart';
import 'earning_screen.dart';
import 'home_screen.dart';
import 'order_screen.dart';
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  int _currentNavIndex = 4;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFF),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 16),
              const _TopBar(),
              const SizedBox(height: 20),
              const _ProfileHeaderCard(),
              const SizedBox(height: 16),
              const _VehicleDetailsCard(),
              const SizedBox(height: 16),
              const _DocumentManagementCard(),
              const SizedBox(height: 16),
              const _AiStatsCard(),
              const SizedBox(height: 16),
              const _AppSettingsCard(),
              const SizedBox(height: 16),
              const _LegalSupportCard(),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _BottomNav(
        currentIndex: _currentNavIndex,
        onTap: (index) => setState(() => _currentNavIndex = index),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                height: 40,
                width: 40,
                decoration: const BoxDecoration(
                  color: Color(0xFFEFF2FA),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: Color(0xFF071A4D),
                  size: 18,
                ),
              ),
            ),
            const SizedBox(width: 14),
            const Text(
              'Profile',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: Color(0xFF071A4D),
              ),
            ),
          ],
        ),
        GestureDetector(
          onTap: () {},
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF2FA),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'Edit',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: Color(0xFF071A4D),
                fontSize: 14,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ProfileHeaderCard extends StatelessWidget {
  const _ProfileHeaderCard();

  @override
  Widget build(BuildContext context) {
    return _WhiteCard(
      child: Row(
        children: [
          Stack(
            children: [
              Container(
                height: 68,
                width: 68,
                decoration: const BoxDecoration(
                  color: Color(0xFFD9DCE5),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const Text(
                  'A',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF6B7280),
                  ),
                ),
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: Container(
                  height: 22,
                  width: 22,
                  decoration: BoxDecoration(
                    color: const Color(0xFF00C853),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: Colors.white,
                    size: 14,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: const [
                  Text(
                    'Alex R.',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF071A4D),
                    ),
                  ),
                  SizedBox(width: 6),
                  Icon(
                    Icons.verified_rounded,
                    color: Color(0xFF00C853),
                    size: 18,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                'Rider ID: FLX9982',
                style: TextStyle(fontSize: 13, color: Color(0xFF6B7280)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _VehicleDetailsCard extends StatelessWidget {
  const _VehicleDetailsCard();

  @override
  Widget build(BuildContext context) {
    return _WhiteCard(
      child: Row(
        children: [
          Container(
            height: 44,
            width: 44,
            decoration: const BoxDecoration(
              color: Color(0xFFEFF2FA),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.two_wheeler_rounded,
              color: Color(0xFF071A4D),
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text(
                'Vehicle Details',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: Color(0xFF071A4D),
                ),
              ),
              SizedBox(height: 3),
              Text(
                'Honda Activa 6G (KA 01 EK 1234)',
                style: TextStyle(fontSize: 13, color: Color(0xFF6B7280)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DocumentManagementCard extends StatelessWidget {
  const _DocumentManagementCard();

  @override
  Widget build(BuildContext context) {
    return _WhiteCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Document Management',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 15,
              color: Color(0xFF071A4D),
            ),
          ),
          const SizedBox(height: 16),
          const _DocumentRow(
            label: 'Driving License',
            status: DocStatus.verified,
          ),
          const SizedBox(height: 14),
          const _DocumentRow(label: 'Aadhaar Card', status: DocStatus.verified),
          const SizedBox(height: 14),
          const _DocumentRow(
            label: 'Vehicle Insurance',
            status: DocStatus.pending,
          ),
        ],
      ),
    );
  }
}

enum DocStatus { verified, pending }

class _DocumentRow extends StatelessWidget {
  final String label;
  final DocStatus status;

  const _DocumentRow({required this.label, required this.status});

  @override
  Widget build(BuildContext context) {
    final isVerified = status == DocStatus.verified;

    return Row(
      children: [
        const Icon(Icons.upload_rounded, color: Color(0xFF071A4D), size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 14, color: Color(0xFF071A4D)),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            color: isVerified
                ? const Color(0xFFE3F9EC)
                : const Color(0xFFEFF0F3),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            isVerified ? 'Verified' : 'Pending',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isVerified
                  ? const Color(0xFF00A34E)
                  : const Color(0xFF6B7280),
            ),
          ),
        ),
      ],
    );
  }
}

class _AiStatsCard extends StatelessWidget {
  const _AiStatsCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFE9F8F0),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'AI Stats Insight',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: Color(0xFF071A4D),
                ),
              ),
              Icon(
                Icons.insights_rounded,
                color: const Color(0xFF00C853).withValues(alpha: 0.7),
                size: 22,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: const [
              _StatColumn(label: 'Accuracy', value: '98%'),
              _StatColumn(label: 'On-Time', value: '96%'),
              _StatColumn(label: 'Rider Rating', value: '4.8★'),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatColumn extends StatelessWidget {
  final String label;
  final String value;
  const _StatColumn({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: Color(0xFF071A4D),
            ),
          ),
        ],
      ),
    );
  }
}

class _AppSettingsCard extends StatelessWidget {
  const _AppSettingsCard();

  @override
  Widget build(BuildContext context) {
    return _WhiteCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'App Settings',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 15,
              color: Color(0xFF071A4D),
            ),
          ),
          const SizedBox(height: 12),
          const _SettingsLinkRow(
            icon: Icons.notifications_none_rounded,
            label: 'Notifications',
          ),
          const SizedBox(height: 10),
          const _SettingsLinkRow(
            icon: Icons.language_rounded,
            label: 'Language',
          ),
        ],
      ),
    );
  }
}

class _LegalSupportCard extends StatelessWidget {
  const _LegalSupportCard();

  @override
  Widget build(BuildContext context) {
    return _WhiteCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Legal & Support',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 15,
              color: Color(0xFF071A4D),
            ),
          ),
          const SizedBox(height: 12),
          const _SettingsLinkRow(
            icon: Icons.support_agent_rounded,
            label: 'Help Center',
          ),
          const SizedBox(height: 10),
          const _SettingsLinkRow(
            icon: Icons.description_outlined,
            label: 'Terms & Privacy Policy',
          ),
          const SizedBox(height: 10),
          const _SettingsLinkRow(
            icon: Icons.logout_rounded,
            label: 'Log Out',
            color: Color(0xFFE24B4A),
          ),
        ],
      ),
    );
  }
}

class _SettingsLinkRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? color;

  const _SettingsLinkRow({required this.icon, required this.label, this.color});

  @override
  Widget build(BuildContext context) {
    final rowColor = color ?? const Color(0xFF071A4D);

    return GestureDetector(
      onTap: () {},
      behavior: HitTestBehavior.opaque,
      child: Row(
        children: [
          Icon(icon, color: rowColor, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(label, style: TextStyle(fontSize: 14, color: rowColor)),
          ),
          Icon(
            Icons.chevron_right_rounded,
            color: Colors.grey.shade400,
            size: 20,
          ),
        ],
      ),
    );
  }
}

class _WhiteCard extends StatelessWidget {
  final Widget child;
  const _WhiteCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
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
      child: child,
    );
  }
}

class _BottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  const _BottomNav({required this.currentIndex, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _NavItem(
                icon: Icons.home_rounded,
                label: 'Home',
                isActive: currentIndex == 0,
                onTap: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (context) => const HomeScreen()),
                  );
                },
              ),
              _NavItem(
                icon: Icons.inventory_2_rounded,
                label: 'Orders',
                isActive: currentIndex == 1,
                onTap: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const OrderScreen(),
                    ),
                  );
                },
              ),
              _NavItem(
                icon: Icons.smart_toy_outlined,
                label: 'AI Help',
                isActive: currentIndex == 2,
                onTap: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const AiHelpScreen(),
                    ),
                  );
                },
              ),
              _NavItem(
                icon: Icons.bar_chart_rounded,
                label: 'Earnings',
                isActive: currentIndex == 3,
                onTap: () => {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const EarningScreen(),
                    ),
                  ),
                },
              ),
              _NavItem(
                icon: Icons.person_rounded,
                label: 'Profile',
                isActive: currentIndex == 4,
                onTap: () => onTap(4),
              ),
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

  const _NavItem({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = isActive ? const Color(0xFF00A34E) : const Color(0xFF9CA3AF);

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 3),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}
