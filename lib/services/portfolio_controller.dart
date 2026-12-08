import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart';
import '../core/utils/money_formatter.dart';
import '../models/holding.dart';
import '../models/order_record.dart';
import '../models/watchlist.dart';
import 'market_data_feed.dart';
import 'storage_service.dart';

class OrderExecutionException implements Exception {
  final String message;
  OrderExecutionException(this.message);
}

class PortfolioController extends ChangeNotifier {
  final StorageService _storage;
  final MarketDataFeed _feed;

  late List<WatchlistModel> _watchlists;
  late String _activeWatchlistId;
  late Decimal _walletBalance;
  late Map<String, Holding> _holdingsBySymbol;
  late List<OrderRecord> _orders;

  PortfolioController({
    required StorageService storage,
    required MarketDataFeed feed,
  })  : _storage = storage,
        _feed = feed {
    _watchlists = _storage.loadWatchlists();
    final savedActiveId = _storage.loadActiveWatchlistId();
    _activeWatchlistId = _watchlists.any((w) => w.id == savedActiveId)
        ? savedActiveId!
        : (_watchlists.isNotEmpty ? _watchlists.first.id : '');
    _walletBalance = _storage.loadWalletBalance();
    _holdingsBySymbol = {
      for (final h in _storage.loadHoldings()) h.symbol: h,
    };
    _orders = _storage.loadOrders();
  }

  List<WatchlistModel> get watchlists => List.unmodifiable(_watchlists);
  String get activeWatchlistId => _activeWatchlistId;
  Decimal get walletBalance => _walletBalance;
  List<Holding> get holdings => _holdingsBySymbol.values.toList();
  List<OrderRecord> get orders => List.unmodifiable(_orders);

  WatchlistModel? get activeWatchlist {
    if (_watchlists.isEmpty) return null;
    return _watchlists.firstWhere(
      (w) => w.id == _activeWatchlistId,
      orElse: () => _watchlists.first,
    );
  }

  Holding? holdingFor(String symbol) => _holdingsBySymbol[symbol];

  // --- Watchlist Operations ---
  void selectWatchlist(String id) {
    if (_activeWatchlistId == id) return;
    _activeWatchlistId = id;
    _storage.saveActiveWatchlistId(id);
    notifyListeners();
  }

  Future<void> createWatchlist(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final newList = WatchlistModel(
      id: 'wl_${DateTime.now().microsecondsSinceEpoch}',
      name: trimmed,
      symbols: [],
    );
    _watchlists = [..._watchlists, newList];
    _activeWatchlistId = newList.id;
    notifyListeners();
    await _storage.saveWatchlists(_watchlists);
    await _storage.saveActiveWatchlistId(_activeWatchlistId);
  }

  Future<void> renameWatchlist(String id, String newName) async {
    final trimmed = newName.trim();
    if (trimmed.isEmpty) return;
    _watchlists = _watchlists
        .map((w) => w.id == id ? w.copyWith(name: trimmed) : w)
        .toList();
    notifyListeners();
    await _storage.saveWatchlists(_watchlists);
  }

  Future<void> deleteWatchlist(String id) async {
    if (_watchlists.length <= 1) return;
    _watchlists = _watchlists.where((w) => w.id != id).toList();
    if (_activeWatchlistId == id) {
      _activeWatchlistId = _watchlists.first.id;
      await _storage.saveActiveWatchlistId(_activeWatchlistId);
    }
    notifyListeners();
    await _storage.saveWatchlists(_watchlists);
  }

  Future<void> toggleStockInWatchlist(String watchlistId, String symbol) async {
    _watchlists = _watchlists.map((w) {
      if (w.id != watchlistId) return w;
      final updated = List<String>.from(w.symbols);
      if (updated.contains(symbol)) {
        updated.remove(symbol);
      } else {
        updated.add(symbol);
      }
      return w.copyWith(symbols: updated);
    }).toList();
    notifyListeners();
    await _storage.saveWatchlists(_watchlists);
  }

  Future<void> removeStockFromWatchlist(String watchlistId, String symbol) async {
    _watchlists = _watchlists.map((w) {
      if (w.id != watchlistId) return w;
      return w.copyWith(
        symbols: w.symbols.where((s) => s != symbol).toList(),
      );
    }).toList();
    notifyListeners();
    await _storage.saveWatchlists(_watchlists);
  }

  Future<void> reorderWatchlist(String watchlistId, int oldIndex, int newIndex) async {
    _watchlists = _watchlists.map((w) {
      if (w.id != watchlistId) return w;
      final items = List<String>.from(w.symbols);
      if (newIndex > oldIndex) {
        newIndex -= 1;
      }
      final moved = items.removeAt(oldIndex);
      items.insert(newIndex, moved);
      return w.copyWith(symbols: items);
    }).toList();
    notifyListeners();
    await _storage.saveWatchlists(_watchlists);
  }

  // --- Order Execution Engine ---
  Future<OrderRecord> placeMarketOrder({
    required String symbol,
    required OrderSide side,
    required int quantity,
  }) async {
    if (quantity <= 0) {
      throw OrderExecutionException('Quantity must be a positive integer.');
    }

    final executionPrice = _feed.currentLtp(symbol).round(scale: 2);
    final totalValue = (executionPrice * Decimal.fromInt(quantity)).round(scale: 2);

    if (side == OrderSide.buy) {
      if (totalValue > _walletBalance) {
        throw OrderExecutionException(
          'Insufficient balance. Required: ${MoneyFormatter.inr(totalValue)}, Available: ${MoneyFormatter.inr(_walletBalance)}',
        );
      }

      _walletBalance = (_walletBalance - totalValue).round(scale: 2);

      final existing = _holdingsBySymbol[symbol];
      if (existing == null) {
        _holdingsBySymbol[symbol] = Holding(
          symbol: symbol,
          quantity: quantity,
          avgCost: executionPrice,
        );
      } else {
        final newQty = existing.quantity + quantity;
        final totalCost = existing.investedValue + totalValue;
        final newAvg = MoneyFormatter.divide(totalCost, Decimal.fromInt(newQty)).round(scale: 2);
        _holdingsBySymbol[symbol] = Holding(
          symbol: symbol,
          quantity: newQty,
          avgCost: newAvg,
        );
      }
    } else {
      final existing = _holdingsBySymbol[symbol];
      final heldQty = existing?.quantity ?? 0;
      if (quantity > heldQty) {
        throw OrderExecutionException(
          'Insufficient holdings. You hold $heldQty shares of $symbol.',
        );
      }

      _walletBalance = (_walletBalance + totalValue).round(scale: 2);

      final remainingQty = heldQty - quantity;
      if (remainingQty == 0) {
        _holdingsBySymbol.remove(symbol);
      } else {
        _holdingsBySymbol[symbol] = Holding(
          symbol: symbol,
          quantity: remainingQty,
          avgCost: existing!.avgCost,
        );
      }
    }

    final record = OrderRecord(
      id: 'ORD-${DateTime.now().millisecondsSinceEpoch.toString().substring(5)}',
      symbol: symbol,
      side: side,
      quantity: quantity,
      executionPrice: executionPrice,
      totalValue: totalValue,
      timestamp: DateTime.now(),
    );

    _orders = [record, ..._orders];
    notifyListeners();

    await Future.wait([
      _storage.saveWalletBalance(_walletBalance),
      _storage.saveHoldings(holdings),
      _storage.saveOrders(_orders),
    ]);

    return record;
  }

  Future<void> resetDemoAccount() async {
    _walletBalance = StorageService.defaultStartingBalance;
    _holdingsBySymbol.clear();
    _orders = [];
    notifyListeners();
    await Future.wait([
      _storage.saveWalletBalance(_walletBalance),
      _storage.saveHoldings([]),
      _storage.saveOrders([]),
    ]);
  }
}
