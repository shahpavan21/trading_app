import 'dart:convert';
import 'package:decimal/decimal.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/holding.dart';
import '../models/order_record.dart';
import '../models/watchlist.dart';

class StorageService {
  static const String _keyWatchlists = '021_watchlists_v1';
  static const String _keyActiveWatchlistId = '021_active_watchlist_v1';
  static const String _keyWalletBalance = '021_wallet_balance_v1';
  static const String _keyHoldings = '021_holdings_v1';
  static const String _keyOrders = '021_orders_v1';

  static final Decimal defaultStartingBalance = Decimal.parse('500000.00'); // ₹5,00,000

  final SharedPreferences _prefs;

  StorageService(this._prefs);

  static Future<StorageService> init() async {
    final prefs = await SharedPreferences.getInstance();
    return StorageService(prefs);
  }

  // --- Watchlists ---
  List<WatchlistModel> loadWatchlists() {
    final raw = _prefs.getString(_keyWatchlists);
    if (raw == null) {
      return const [
        WatchlistModel(
          id: 'wl_nifty_leaders',
          name: 'Nifty Core',
          symbols: ['RELIANCE', 'TCS', 'INFY', 'HDFCBANK', 'BHARTIARTL'],
        ),
        WatchlistModel(
          id: 'wl_banks',
          name: 'Banking',
          symbols: ['HDFCBANK', 'ICICIBANK', 'SBIN', 'AXISBANK'],
        ),
      ];
    }
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => WatchlistModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveWatchlists(List<WatchlistModel> lists) async {
    final encoded = jsonEncode(lists.map((e) => e.toJson()).toList());
    await _prefs.setString(_keyWatchlists, encoded);
  }

  String? loadActiveWatchlistId() => _prefs.getString(_keyActiveWatchlistId);

  Future<void> saveActiveWatchlistId(String id) async {
    await _prefs.setString(_keyActiveWatchlistId, id);
  }

  // --- Wallet ---
  Decimal loadWalletBalance() {
    final raw = _prefs.getString(_keyWalletBalance);
    if (raw == null) return defaultStartingBalance;
    return Decimal.parse(raw);
  }

  Future<void> saveWalletBalance(Decimal balance) async {
    await _prefs.setString(_keyWalletBalance, balance.round(scale: 2).toString());
  }

  // --- Holdings ---
  List<Holding> loadHoldings() {
    final raw = _prefs.getString(_keyHoldings);
    if (raw == null) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => Holding.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveHoldings(List<Holding> holdings) async {
    final encoded = jsonEncode(holdings.map((e) => e.toJson()).toList());
    await _prefs.setString(_keyHoldings, encoded);
  }

  // --- Order History ---
  List<OrderRecord> loadOrders() {
    final raw = _prefs.getString(_keyOrders);
    if (raw == null) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => OrderRecord.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveOrders(List<OrderRecord> orders) async {
    final encoded = jsonEncode(orders.map((e) => e.toJson()).toList());
    await _prefs.setString(_keyOrders, encoded);
  }
}
