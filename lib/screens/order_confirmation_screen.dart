import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/money_formatter.dart';
import '../models/order_record.dart';

class OrderConfirmationScreen extends StatelessWidget {
  final OrderRecord record;

  const OrderConfirmationScreen({super.key, required this.record});

  @override
  Widget build(BuildContext context) {
    final isBuy = record.side == OrderSide.buy;
    final badgeColor = isBuy ? AppTheme.gainGreen : AppTheme.lossRed;

    return Scaffold(
      appBar: AppBar(title: const Text('Order Executed')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.check_circle, color: AppTheme.gainGreen, size: 68),
              const SizedBox(height: 16),
              Text(
                '${isBuy ? 'Bought' : 'Sold'} ${record.quantity} ${record.symbol}',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                'Order ID: ${record.id}',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade400, fontSize: 13),
              ),
              const SizedBox(height: 24),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _DetailRow(
                        label: 'Side',
                        value: record.side.name.toUpperCase(),
                        valueColor: badgeColor,
                      ),
                      const Divider(height: 20),
                      _DetailRow(label: 'Quantity', value: '${record.quantity} shares'),
                      const Divider(height: 20),
                      _DetailRow(
                        label: 'Execution Price (LTP)',
                        value: MoneyFormatter.inr(record.executionPrice),
                      ),
                      const Divider(height: 20),
                      _DetailRow(
                        label: 'Total Order Value',
                        value: MoneyFormatter.inr(record.totalValue),
                      ),
                      const Divider(height: 20),
                      _DetailRow(
                        label: 'Timestamp',
                        value: DateFormat('dd MMM yyyy, hh:mm:ss a').format(record.timestamp),
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: const Text('Done', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _DetailRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(color: Colors.grey.shade400, fontSize: 13)),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 14,
            color: valueColor,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
