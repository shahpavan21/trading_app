import 'package:decimal/decimal.dart';
import '../core/utils/money_formatter.dart';

enum TickDirection { up, down, flat }

class StockTick {
  final String symbol;
  final Decimal openPrice;
  final Decimal ltp;
  final Decimal previousLtp;
  final int sequence;
  final DateTime timestamp;

  const StockTick({
    required this.symbol,
    required this.openPrice,
    required this.ltp,
    required this.previousLtp,
    required this.sequence,
    required this.timestamp,
  });

  Decimal get change => (ltp - openPrice).round(scale: 2);

  Decimal get changePercent {
    if (openPrice == Decimal.zero) return Decimal.zero;
    return MoneyFormatter.divide(change * Decimal.fromInt(100), openPrice).round(scale: 2);
  }

  TickDirection get direction {
    if (ltp > previousLtp) return TickDirection.up;
    if (ltp < previousLtp) return TickDirection.down;
    return TickDirection.flat;
  }
}
