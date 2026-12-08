import 'package:flutter/material.dart';
import '../core/constants/stock_universe.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/money_formatter.dart';
import '../models/stock_tick.dart';
import '../services/market_data_feed.dart';
import '../services/portfolio_controller.dart';

class StockPickerSheet extends StatelessWidget {
  final String watchlistId;
  final PortfolioController portfolio;
  final MarketDataFeed feed;

  const StockPickerSheet({
    super.key,
    required this.watchlistId,
    required this.portfolio,
    required this.feed,
  });

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.72,
      minChildSize: 0.5,
      maxChildSize: 0.92,
      expand: false,
      builder: (context, scrollController) {
        return ListenableBuilder(
          listenable: portfolio,
          builder: (context, _) {
            final watchlist = portfolio.watchlists.firstWhere((w) => w.id == watchlistId);
            return Column(
              children: [
                const SizedBox(height: 12),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade700,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Add Stocks to ${watchlist.name}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${watchlist.symbols.length}/10 added',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey.shade400,
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(),
                Expanded(
                  child: ListView.separated(
                    controller: scrollController,
                    itemCount: StockUniverse.stocks.length,
                    separatorBuilder: (_, __) => const Divider(indent: 16, endIndent: 16),
                    itemBuilder: (context, index) {
                      final seed = StockUniverse.stocks[index];
                      final isAdded = watchlist.symbols.contains(seed.symbol);

                      return ListTile(
                        title: Text(
                          seed.symbol,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                        ),
                        subtitle: Text(
                          seed.name,
                          style: TextStyle(fontSize: 12, color: Colors.grey.shade400),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ValueListenableBuilder<StockTick>(
                              valueListenable: feed.listenableFor(seed.symbol),
                              builder: (_, tick, __) {
                                return Text(
                                  '₹${MoneyFormatter.price(tick.ltp)}',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    fontFeatures: [FontFeature.tabularFigures()],
                                  ),
                                );
                              },
                            ),
                            const SizedBox(width: 12),
                            IconButton.filledTonal(
                              style: IconButton.styleFrom(
                                backgroundColor: isAdded
                                    ? AppTheme.gainGreen.withValues(alpha: 0.2)
                                    : AppTheme.borderDark,
                              ),
                              icon: Icon(
                                isAdded ? Icons.check : Icons.add,
                                color: isAdded ? AppTheme.gainGreen : Colors.white,
                                size: 20,
                              ),
                              onPressed: () {
                                portfolio.toggleStockInWatchlist(watchlistId, seed.symbol);
                              },
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
