import 'package:decimal/decimal.dart';

class StockSeed {
  final String symbol;
  final String name;
  final Decimal initialPrice;

  const StockSeed({
    required this.symbol,
    required this.name,
    required this.initialPrice,
  });
}

class StockUniverse {
  static final List<StockSeed> stocks = [
    StockSeed(symbol: 'RELIANCE', name: 'Reliance Industries Ltd.', initialPrice: Decimal.parse('1295.50')),
    StockSeed(symbol: 'TCS', name: 'Tata Consultancy Services', initialPrice: Decimal.parse('4120.00')),
    StockSeed(symbol: 'INFY', name: 'Infosys Ltd.', initialPrice: Decimal.parse('1865.75')),
    StockSeed(symbol: 'HDFCBANK', name: 'HDFC Bank Ltd.', initialPrice: Decimal.parse('1742.30')),
    StockSeed(symbol: 'ICICIBANK', name: 'ICICI Bank Ltd.', initialPrice: Decimal.parse('1288.90')),
    StockSeed(symbol: 'SBIN', name: 'State Bank of India', initialPrice: Decimal.parse('834.45')),
    StockSeed(symbol: 'ITC', name: 'ITC Ltd.', initialPrice: Decimal.parse('478.20')),
    StockSeed(symbol: 'LT', name: 'Larsen & Toubro Ltd.', initialPrice: Decimal.parse('3640.80')),
    StockSeed(symbol: 'BHARTIARTL', name: 'Bharti Airtel Ltd.', initialPrice: Decimal.parse('1615.60')),
    StockSeed(symbol: 'AXISBANK', name: 'Axis Bank Ltd.', initialPrice: Decimal.parse('1154.15')),
  ];

  static final Map<String, StockSeed> bySymbol = {
    for (final s in stocks) s.symbol: s,
  };
}
