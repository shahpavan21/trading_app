import 'package:decimal/decimal.dart';
import '../core/utils/money_formatter.dart';

class Holding {
  final String symbol;
  final int quantity;
  final Decimal avgCost;

  const Holding({
    required this.symbol,
    required this.quantity,
    required this.avgCost,
  });

  Decimal get investedValue => (avgCost * Decimal.fromInt(quantity)).round(scale: 2);

  Decimal currentValue(Decimal ltp) => (ltp * Decimal.fromInt(quantity)).round(scale: 2);

  Decimal pnl(Decimal ltp) => (currentValue(ltp) - investedValue).round(scale: 2);

  Decimal pnlPercent(Decimal ltp) {
    if (investedValue == Decimal.zero) return Decimal.zero;
    return MoneyFormatter.divide(pnl(ltp) * Decimal.fromInt(100), investedValue).round(scale: 2);
  }

  Map<String, dynamic> toJson() => {
        'symbol': symbol,
        'quantity': quantity,
        'avgCost': avgCost.toString(),
      };

  factory Holding.fromJson(Map<String, dynamic> json) {
    return Holding(
      symbol: json['symbol'] as String,
      quantity: json['quantity'] as int,
      avgCost: Decimal.parse(json['avgCost'] as String),
    );
  }
}
