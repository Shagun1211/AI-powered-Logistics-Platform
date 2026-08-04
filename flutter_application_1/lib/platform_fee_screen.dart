import 'package:flutter/material.dart';

class FeeRecord {
  final String orderId;
  final String date;
  final double orderAmount;
  final double feePercent;

  const FeeRecord({
    required this.orderId,
    required this.date,
    required this.orderAmount,
    this.feePercent = 0.15,
  });

  double get feeAmount => orderAmount * feePercent;
  double get payoutAmount => orderAmount - feeAmount;
}

class PlatformFeeScreen extends StatelessWidget {
  const PlatformFeeScreen({super.key});

  static const List<FeeRecord> records = [
    FeeRecord(orderId: 'FLX2291', date: 'Today, 2:40 PM', orderAmount: 300),
    FeeRecord(orderId: 'FLX2285', date: 'Today, 11:15 AM', orderAmount: 210),
    FeeRecord(orderId: 'FLX2280', date: 'Yesterday, 6:05 PM', orderAmount: 150),
    FeeRecord(orderId: 'FLX2276', date: 'Yesterday, 1:20 PM', orderAmount: 245),
    FeeRecord(orderId: 'FLX2270', date: '2 days ago', orderAmount: 335),
  ];

  double get _totalOrderValue =>
      records.fold(0, (sum, r) => sum + r.orderAmount);
  double get _totalFee => records.fold(0, (sum, r) => sum + r.feeAmount);
  double get _totalPayout => records.fold(0, (sum, r) => sum + r.payoutAmount);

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
              _TopBar(),
              const SizedBox(height: 20),
              _SummaryCard(
                totalOrderValue: _totalOrderValue,
                totalFee: _totalFee,
                totalPayout: _totalPayout,
              ),
              const SizedBox(height: 24),
              const Text(
                'Order-wise Breakdown',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF071A4D),
                ),
              ),
              const SizedBox(height: 12),
              ...records.map(
                (r) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _FeeRecordCard(record: r),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context) {
    return Row(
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
        const Text(
          'Platform Fee History',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Color(0xFF071A4D),
          ),
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final double totalOrderValue;
  final double totalFee;
  final double totalPayout;

  const _SummaryCard({
    required this.totalOrderValue,
    required this.totalFee,
    required this.totalPayout,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF071A4D),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF071A4D).withValues(alpha: 0.25),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'This week',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.7),
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _SummaryColumn(
                  label: 'Total Orders',
                  value: '\u20B9${totalOrderValue.toStringAsFixed(0)}',
                  color: Colors.white,
                ),
              ),
              Expanded(
                child: _SummaryColumn(
                  label: 'Platform Fee',
                  value: '-\u20B9${totalFee.toStringAsFixed(0)}',
                  color: const Color(0xFFFF8A80),
                ),
              ),
              Expanded(
                child: _SummaryColumn(
                  label: 'You Received',
                  value: '\u20B9${totalPayout.toStringAsFixed(0)}',
                  color: const Color(0xFF00E38C),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryColumn extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _SummaryColumn({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.6),
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.bold,
            fontSize: 15,
          ),
        ),
      ],
    );
  }
}

class _FeeRecordCard extends StatelessWidget {
  final FeeRecord record;
  const _FeeRecordCard({required this.record});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF071A4D).withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Order #${record.orderId}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: Color(0xFF071A4D),
                ),
              ),
              Text(
                record.date,
                style: const TextStyle(fontSize: 12, color: Color(0xFF9CA3AF)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: Color(0xFFEFF2FA)),
          const SizedBox(height: 12),
          _FeeLine(
            label: 'Order Amount',
            value: '\u20B9${record.orderAmount.toStringAsFixed(0)}',
          ),
          const SizedBox(height: 6),
          _FeeLine(
            label:
                'Platform Fee (${(record.feePercent * 100).toStringAsFixed(0)}%)',
            value: '-\u20B9${record.feeAmount.toStringAsFixed(0)}',
            valueColor: const Color(0xFFE24B4A),
          ),
          const SizedBox(height: 8),
          const Divider(height: 1, color: Color(0xFFEFF2FA)),
          const SizedBox(height: 8),
          _FeeLine(
            label: 'You Received',
            value: '\u20B9${record.payoutAmount.toStringAsFixed(0)}',
            valueColor: const Color(0xFF00A34E),
            bold: true,
          ),
        ],
      ),
    );
  }
}

class _FeeLine extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final bool bold;

  const _FeeLine({
    required this.label,
    required this.value,
    this.valueColor,
    this.bold = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            color: bold ? const Color(0xFF071A4D) : const Color(0xFF6B7280),
            fontWeight: bold ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: bold ? 15 : 13,
            fontWeight: bold ? FontWeight.bold : FontWeight.w600,
            color: valueColor ?? const Color(0xFF071A4D),
          ),
        ),
      ],
    );
  }
}
