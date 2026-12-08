import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import '../core/constants/stock_universe.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/money_formatter.dart';
import '../models/stock_tick.dart';
import '../services/market_data_feed.dart';
import '../services/portfolio_controller.dart';
import '../widgets/price_flash_badge.dart';
import 'order_ticket_screen.dart';

class MarketScreen extends StatelessWidget {
  final MarketDataFeed feed;
  final PortfolioController portfolio;

  const MarketScreen({
    super.key,
    required this.feed,
    required this.portfolio,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Live Market Feed'),
        actions: [
          ListenableBuilder(
            listenable: feed,
            builder: (context, _) {
              return IconButton(
                tooltip: feed.isRunning ? 'Pause Feed' : 'Resume Feed',
                icon: Icon(
                  feed.isRunning ? Icons.pause_circle_outline : Icons.play_circle_outline,
                  color: feed.isRunning ? AppTheme.gainGreen : Colors.amber,
                ),
                onPressed: feed.toggleRunning,
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          ListenableBuilder(
            listenable: feed,
            builder: (context, _) {
              return Container(
                margin: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceDark,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.borderDark),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Mock Feed Tick Rate',
                          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppTheme.accentBlue.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '${feed.ticksPerSecondPerStock} ticks/stock (${feed.totalTicksPerSecond} ticks/sec)',
                            style: const TextStyle(
                              color: AppTheme.accentBlue,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      value: feed.ticksPerSecondPerStock.toDouble(),
                      min: 1,
                      max: 15,
                      divisions: 14,
                      label: '${feed.ticksPerSecondPerStock}/s per stock',
                      onChanged: (v) => feed.setTickRate(v.round()),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Normal (1-2/s)', style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
                        Text('Stress Test (5-15/s = 50-150 ticks/sec)',
                            style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(
              children: [
                Text('SYMBOL', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.grey.shade500)),
                const Spacer(),
                Text('CHANGE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.grey.shade500)),
                const SizedBox(width: 36),
                Text('LTP', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.grey.shade500)),
              ],
            ),
          ),
          const Divider(),
          Expanded(
            child: ListView.separated(
              itemCount: StockUniverse.stocks.length,
              separatorBuilder: (_, __) => const Divider(),
              itemBuilder: (context, index) {
                final stock = StockUniverse.stocks[index];
                return InkWell(
                  key: ValueKey('market_${stock.symbol}'),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => OrderTicketScreen(
                          initialSymbol: stock.symbol,
                          portfolio: portfolio,
                          feed: feed,
                        ),
                      ),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                stock.symbol,
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                stock.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 12, color: Colors.grey.shade400),
                              ),
                            ],
                          ),
                        ),
                        ValueListenableBuilder<StockTick>(
                          valueListenable: feed.listenableFor(stock.symbol),
                          builder: (context, tick, _) {
                            final isPositive = tick.change >= Decimal.zero;
                            final color = isPositive ? AppTheme.gainGreen : AppTheme.lossRed;
                            final sign = tick.change > Decimal.zero ? '+' : '';

                            return Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      '$sign${MoneyFormatter.price(tick.change)}',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: color,
                                        fontFeatures: const [FontFeature.tabularFigures()],
                                      ),
                                    ),
                                    Text(
                                      MoneyFormatter.signedPercent(tick.changePercent),
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: color,
                                        fontFeatures: const [FontFeature.tabularFigures()],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(width: 14),
                                SizedBox(
                                  width: 102,
                                  child: Align(
                                    alignment: Alignment.centerRight,
                                    child: PriceFlashBadge(tick: tick),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
