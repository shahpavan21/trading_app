import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/money_formatter.dart';
import '../models/holding.dart';
import '../models/order_record.dart';
import '../services/market_data_feed.dart';
import '../services/portfolio_controller.dart';
import 'order_ticket_screen.dart';

enum HoldingsSortBy { pnlDesc, symbolAsc, currentValueDesc }

class HoldingsScreen extends StatefulWidget {
  final PortfolioController portfolio;
  final MarketDataFeed feed;

  const HoldingsScreen({
    super.key,
    required this.portfolio,
    required this.feed,
  });

  @override
  State<HoldingsScreen> createState() => _HoldingsScreenState();
}

class _HoldingsScreenState extends State<HoldingsScreen> {
  HoldingsSortBy _sortBy = HoldingsSortBy.pnlDesc;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Holdings & Portfolio'),
        actions: [
          PopupMenuButton<HoldingsSortBy>(
            icon: const Icon(Icons.sort),
            tooltip: 'Sort Holdings',
            initialValue: _sortBy,
            onSelected: (val) => setState(() => _sortBy = val),
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: HoldingsSortBy.pnlDesc,
                child: Text('Sort by P&L (High to Low)'),
              ),
              PopupMenuItem(
                value: HoldingsSortBy.currentValueDesc,
                child: Text('Sort by Current Value'),
              ),
              PopupMenuItem(
                value: HoldingsSortBy.symbolAsc,
                child: Text('Sort by Symbol (A-Z)'),
              ),
            ],
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: widget.portfolio,
        builder: (context, _) {
          final holdings = widget.portfolio.holdings;
          if (holdings.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.pie_chart_outline, size: 52, color: Colors.grey.shade600),
                    const SizedBox(height: 12),
                    const Text(
                      'No active holdings yet',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Available Margin: ${MoneyFormatter.inr(widget.portfolio.walletBalance)}',
                      style: const TextStyle(color: AppTheme.gainGreen, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => OrderTicketScreen(
                              initialSymbol: 'RELIANCE',
                              portfolio: widget.portfolio,
                              feed: widget.feed,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.add_shopping_cart),
                      label: const Text('Place First Order'),
                    ),
                  ],
                ),
              ),
            );
          }

          final heldListenables = holdings
              .map((h) => widget.feed.listenableFor(h.symbol))
              .toList();
          final mergedTicks = Listenable.merge(heldListenables);

          return AnimatedBuilder(
            animation: mergedTicks,
            builder: (context, _) {
              Decimal totalInvested = Decimal.zero;
              Decimal totalCurrentValue = Decimal.zero;

              for (final h in holdings) {
                final ltp = widget.feed.currentLtp(h.symbol);
                totalInvested += h.investedValue;
                totalCurrentValue += h.currentValue(ltp);
              }

              final totalPnl = (totalCurrentValue - totalInvested).round(scale: 2);
              final totalPnlPct = totalInvested == Decimal.zero
                  ? Decimal.zero
                  : MoneyFormatter.divide(totalPnl * Decimal.fromInt(100), totalInvested)
                      .round(scale: 2);

              final sortedHoldings = List<Holding>.from(holdings);
              sortedHoldings.sort((a, b) {
                switch (_sortBy) {
                  case HoldingsSortBy.pnlDesc:
                    final pnlA = a.pnl(widget.feed.currentLtp(a.symbol));
                    final pnlB = b.pnl(widget.feed.currentLtp(b.symbol));
                    final cmp = pnlB.compareTo(pnlA);
                    return cmp != 0 ? cmp : a.symbol.compareTo(b.symbol);
                  case HoldingsSortBy.currentValueDesc:
                    final valA = a.currentValue(widget.feed.currentLtp(a.symbol));
                    final valB = b.currentValue(widget.feed.currentLtp(b.symbol));
                    final cmp = valB.compareTo(valA);
                    return cmp != 0 ? cmp : a.symbol.compareTo(b.symbol);
                  case HoldingsSortBy.symbolAsc:
                    return a.symbol.compareTo(b.symbol);
                }
              });

              return Column(
                children: [
                  _PortfolioSummaryCard(
                    walletBalance: widget.portfolio.walletBalance,
                    totalInvested: totalInvested,
                    totalCurrentValue: totalCurrentValue,
                    totalPnl: totalPnl,
                    totalPnlPct: totalPnlPct,
                  ),
                  Expanded(
                    child: ListView.separated(
                      padding: const EdgeInsets.only(bottom: 24),
                      itemCount: sortedHoldings.length,
                      separatorBuilder: (_, __) => const Divider(),
                      itemBuilder: (context, index) {
                        final h = sortedHoldings[index];
                        final ltp = widget.feed.currentLtp(h.symbol);
                        return _HoldingRow(
                          key: ValueKey('holding_${h.symbol}'),
                          holding: h,
                          ltp: ltp,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => OrderTicketScreen(
                                  initialSymbol: h.symbol,
                                  initialSide: OrderSide.sell,
                                  portfolio: widget.portfolio,
                                  feed: widget.feed,
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _PortfolioSummaryCard extends StatelessWidget {
  final Decimal walletBalance;
  final Decimal totalInvested;
  final Decimal totalCurrentValue;
  final Decimal totalPnl;
  final Decimal totalPnlPct;

  const _PortfolioSummaryCard({
    required this.walletBalance,
    required this.totalInvested,
    required this.totalCurrentValue,
    required this.totalPnl,
    required this.totalPnlPct,
  });

  @override
  Widget build(BuildContext context) {
    final isGain = totalPnl >= Decimal.zero;
    final pnlColor = isGain ? AppTheme.gainGreen : AppTheme.lossRed;

    return Card(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Invested', style: TextStyle(fontSize: 12, color: Colors.grey.shade400)),
                    const SizedBox(height: 4),
                    Text(
                      MoneyFormatter.inr(totalInvested),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('Current Value', style: TextStyle(fontSize: 12, color: Colors.grey.shade400)),
                    const SizedBox(height: 4),
                    Text(
                      MoneyFormatter.inr(totalCurrentValue),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Total P&L', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                Text(
                  '${MoneyFormatter.signedInr(totalPnl)} (${MoneyFormatter.signedPercent(totalPnlPct)})',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: pnlColor,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Available Cash', style: TextStyle(fontSize: 12, color: Colors.grey.shade400)),
                Text(
                  MoneyFormatter.inr(walletBalance),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _HoldingRow extends StatelessWidget {
  final Holding holding;
  final Decimal ltp;
  final VoidCallback onTap;

  const _HoldingRow({
    super.key,
    required this.holding,
    required this.ltp,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final currentVal = holding.currentValue(ltp);
    final pnl = holding.pnl(ltp);
    final pnlPct = holding.pnlPercent(ltp);
    final isGain = pnl >= Decimal.zero;
    final pnlColor = isGain ? AppTheme.gainGreen : AppTheme.lossRed;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Text(
                      holding.symbol,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppTheme.borderDark,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        '${holding.quantity} qty',
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
                Text(
                  '${MoneyFormatter.signedInr(pnl)} (${MoneyFormatter.signedPercent(pnlPct)})',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: pnlColor,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Avg: ₹${MoneyFormatter.price(holding.avgCost)}  •  LTP: ₹${MoneyFormatter.price(ltp)}',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade400,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                Text(
                  'Val: ${MoneyFormatter.inr(currentVal)}',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade300,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
