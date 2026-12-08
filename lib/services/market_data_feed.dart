import 'dart:async';
import 'dart:math';
import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart';
import '../core/constants/stock_universe.dart';
import '../models/stock_tick.dart';

/// Single source of truth for real-time prices across the entire app.
/// Uses per-symbol ValueNotifiers so UI widgets rebuild strictly in isolation.
class MarketDataFeed extends ChangeNotifier {
  final Random _random = Random();
  final Map<String, ValueNotifier<StockTick>> _notifiers = {};

  Timer? _timer;
  int _ticksPerSecondPerStock = 2; // Default: 2 ticks/sec/stock (20 ticks/sec overall)
  bool _isRunning = true;

  MarketDataFeed() {
    final now = DateTime.now();
    for (final stock in StockUniverse.stocks) {
      _notifiers[stock.symbol] = ValueNotifier<StockTick>(
        StockTick(
          symbol: stock.symbol,
          openPrice: stock.initialPrice,
          ltp: stock.initialPrice,
          previousLtp: stock.initialPrice,
          sequence: 0,
          timestamp: now,
        ),
      );
    }
    _startTimer();
  }

  int get ticksPerSecondPerStock => _ticksPerSecondPerStock;
  int get totalTicksPerSecond => _ticksPerSecondPerStock * StockUniverse.stocks.length;
  bool get isRunning => _isRunning;

  ValueListenable<StockTick> listenableFor(String symbol) {
    final notifier = _notifiers[symbol];
    if (notifier == null) {
      throw ArgumentError('Unknown symbol: $symbol');
    }
    return notifier;
  }

  StockTick currentTick(String symbol) => listenableFor(symbol).value;

  Decimal currentLtp(String symbol) => currentTick(symbol).ltp;

  void setTickRate(int ticksPerSecPerStock) {
    final clamped = ticksPerSecPerStock.clamp(1, 20);
    if (_ticksPerSecondPerStock == clamped) return;
    _ticksPerSecondPerStock = clamped;
    if (_isRunning) {
      _startTimer();
    }
    notifyListeners();
  }

  void toggleRunning() {
    _isRunning = !_isRunning;
    if (_isRunning) {
      _startTimer();
    } else {
      _timer?.cancel();
    }
    notifyListeners();
  }

  void _startTimer() {
    _timer?.cancel();
    final totalHz = _ticksPerSecondPerStock * StockUniverse.stocks.length;
    const minIntervalMs = 20; // Cap timer firing at 50Hz max, batch ticks if needed
    final rawIntervalMs = (1000 / totalHz).round();
    final intervalMs = rawIntervalMs < minIntervalMs ? minIntervalMs : rawIntervalMs;
    final ticksPerCycle = (totalHz * intervalMs / 1000).ceil().clamp(1, 20);

    _timer = Timer.periodic(Duration(milliseconds: intervalMs), (_) {
      for (int i = 0; i < ticksPerCycle; i++) {
        _emitSingleTick();
      }
    });
  }

  void _emitSingleTick() {
    final stocks = StockUniverse.stocks;
    final symbol = stocks[_random.nextInt(stocks.length)].symbol;
    final notifier = _notifiers[symbol]!;
    final current = notifier.value;

    // Random walk in paise (-0.35% to +0.35%, minimum 5 paise tick size)
    final bpsChange = (_random.nextDouble() * 0.007) - 0.0035;
    final currentPaise = (current.ltp * Decimal.fromInt(100)).toBigInt().toInt();
    int deltaPaise = (currentPaise * bpsChange).round();
    if (deltaPaise == 0) {
      deltaPaise = _random.nextBool() ? 5 : -5;
    } else {
      // Snap to nearest 5 paise (0.05 INR NSE tick size)
      deltaPaise = (deltaPaise / 5).round() * 5;
      if (deltaPaise == 0) deltaPaise = _random.nextBool() ? 5 : -5;
    }

    final nextPaise = max(100, currentPaise + deltaPaise); // Floor at ₹1.00
    final nextLtp = (Decimal.fromInt(nextPaise) / Decimal.fromInt(100)).toDecimal(scaleOnInfinitePrecision: 2);

    notifier.value = StockTick(
      symbol: symbol,
      openPrice: current.openPrice,
      ltp: nextLtp,
      previousLtp: current.ltp,
      sequence: current.sequence + 1,
      timestamp: DateTime.now(),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final notifier in _notifiers.values) {
      notifier.dispose();
    }
    super.dispose();
  }
}
