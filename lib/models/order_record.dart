import 'package:decimal/decimal.dart';

enum OrderSide { buy, sell }

class OrderRecord {
  final String id;
  final String symbol;
  final OrderSide side;
  final int quantity;
  final Decimal executionPrice;
  final Decimal totalValue;
  final DateTime timestamp;

  const OrderRecord({
    required this.id,
    required this.symbol,
    required this.side,
    required this.quantity,
    required this.executionPrice,
    required this.totalValue,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'symbol': symbol,
        'side': side.name,
        'quantity': quantity,
        'executionPrice': executionPrice.toString(),
        'totalValue': totalValue.toString(),
        'timestamp': timestamp.toIso8601String(),
      };

  factory OrderRecord.fromJson(Map<String, dynamic> json) {
    return OrderRecord(
      id: json['id'] as String,
      symbol: json['symbol'] as String,
      side: OrderSide.values.byName(json['side'] as String),
      quantity: json['quantity'] as int,
      executionPrice: Decimal.parse(json['executionPrice'] as String),
      totalValue: Decimal.parse(json['totalValue'] as String),
      timestamp: DateTime.parse(json['timestamp'] as String),
    );
  }
}
