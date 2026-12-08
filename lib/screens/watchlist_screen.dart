import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import '../core/constants/stock_universe.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/money_formatter.dart';
import '../models/stock_tick.dart';
import '../models/watchlist.dart';
import '../services/market_data_feed.dart';
import '../services/portfolio_controller.dart';
import '../widgets/price_flash_badge.dart';
import '../widgets/stock_picker_sheet.dart';
import 'order_ticket_screen.dart';

class WatchlistScreen extends StatelessWidget {
  final PortfolioController portfolio;
  final MarketDataFeed feed;

  const WatchlistScreen({
    super.key,
    required this.portfolio,
    required this.feed,
  });

  void _openTicket(BuildContext context, String symbol) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => OrderTicketScreen(
          initialSymbol: symbol,
          portfolio: portfolio,
          feed: feed,
        ),
      ),
    );
  }

  void _showCreateDialog(BuildContext context) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New Watchlist'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'e.g., IT & Tech'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              portfolio.createWatchlist(controller.text);
              Navigator.pop(ctx);
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  void _showRenameDialog(BuildContext context, WatchlistModel watchlist) {
    final controller = TextEditingController(text: watchlist.name);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rename Watchlist'),
        content: TextField(
          controller: controller,
          autofocus: true,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              portfolio.renameWatchlist(watchlist.id, controller.text);
              Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _openStockPicker(BuildContext context, String watchlistId) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surfaceDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => StockPickerSheet(
        watchlistId: watchlistId,
        portfolio: portfolio,
        feed: feed,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: portfolio,
      builder: (context, _) {
        final watchlists = portfolio.watchlists;
        final active = portfolio.activeWatchlist;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Watchlists'),
            actions: [
              if (active != null) ...[
                IconButton(
                  tooltip: 'Add Stocks',
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: () => _openStockPicker(context, active.id),
                ),
                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'new') _showCreateDialog(context);
                    if (value == 'rename') _showRenameDialog(context, active);
                    if (value == 'delete') portfolio.deleteWatchlist(active.id);
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(value: 'new', child: Text('Create Watchlist')),
                    const PopupMenuItem(value: 'rename', child: Text('Rename Current')),
                    if (watchlists.length > 1)
                      const PopupMenuItem(
                        value: 'delete',
                        child: Text('Delete Current', style: TextStyle(color: AppTheme.lossRed)),
                      ),
                  ],
                ),
              ],
            ],
          ),
          body: Column(
            children: [
              SizedBox(
                height: 48,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  scrollDirection: Axis.horizontal,
                  itemCount: watchlists.length + 1,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    if (index == watchlists.length) {
                      return ActionChip(
                        avatar: const Icon(Icons.add, size: 16),
                        label: const Text('New'),
                        onPressed: () => _showCreateDialog(context),
                      );
                    }
                    final wl = watchlists[index];
                    final isSelected = wl.id == active?.id;
                    return ChoiceChip(
                      label: Text('${wl.name} (${wl.symbols.length})'),
                      selected: isSelected,
                      onSelected: (_) => portfolio.selectWatchlist(wl.id),
                    );
                  },
                ),
              ),
              const Divider(),
              if (active == null || active.symbols.isEmpty)
                Expanded(
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.bookmark_border, size: 48, color: Colors.grey.shade600),
                        const SizedBox(height: 12),
                        const Text(
                          'This watchlist is empty',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Add stocks from the 10 tracked NSE equities',
                          style: TextStyle(color: Colors.grey.shade400, fontSize: 13),
                        ),
                        const SizedBox(height: 16),
                        if (active != null)
                          FilledButton.icon(
                            onPressed: () => _openStockPicker(context, active.id),
                            icon: const Icon(Icons.add),
                            label: const Text('Add Stocks'),
                          ),
                      ],
                    ),
                  ),
                )
              else
                Expanded(
                  child: ReorderableListView.builder(
                    padding: const EdgeInsets.only(bottom: 24),
                    itemCount: active.symbols.length,
                    onReorder: (oldIndex, newIndex) {
                      portfolio.reorderWatchlist(active.id, oldIndex, newIndex);
                    },
                    itemBuilder: (context, index) {
                      final symbol = active.symbols[index];
                      return _WatchlistRow(
                        key: ValueKey('${active.id}_$symbol'),
                        symbol: symbol,
                        index: index,
                        feed: feed,
                        onTap: () => _openTicket(context, symbol),
                        onRemove: () => portfolio.removeStockFromWatchlist(active.id, symbol),
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _WatchlistRow extends StatelessWidget {
  final String symbol;
  final int index;
  final MarketDataFeed feed;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  const _WatchlistRow({
    super.key,
    required this.symbol,
    required this.index,
    required this.feed,
    required this.onTap,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final seed = StockUniverse.bySymbol[symbol];

    return Dismissible(
      key: ValueKey('dismiss_$symbol'),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onRemove(),
      background: Container(
        color: AppTheme.lossRed.withValues(alpha: 0.85),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete_outline, color: Colors.white),
      ),
      child: Material(
        color: AppTheme.bgDark,
        child: InkWell(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppTheme.borderDark)),
            ),
            child: Row(
              children: [
                ReorderableDragStartListener(
                  index: index,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: Icon(Icons.drag_indicator, color: Colors.grey.shade600, size: 20),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        symbol,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        seed?.name ?? 'NSE Equity',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade400),
                      ),
                    ],
                  ),
                ),
                ValueListenableBuilder<StockTick>(
                  valueListenable: feed.listenableFor(symbol),
                  builder: (context, tick, _) {
                    final isPositive = tick.change >= Decimal.zero;
                    final changeColor = isPositive ? AppTheme.gainGreen : AppTheme.lossRed;
                    final sign = tick.change > Decimal.zero ? '+' : '';

                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            PriceFlashBadge(tick: tick),
                            const SizedBox(height: 2),
                            Text(
                              '$sign${MoneyFormatter.price(tick.change)} (${MoneyFormatter.signedPercent(tick.changePercent)})',
                              style: TextStyle(
                                fontSize: 12,
                                color: changeColor,
                                fontFeatures: const [FontFeature.tabularFigures()],
                              ),
                            ),
                          ],
                        ),
                        IconButton(
                          icon: Icon(Icons.close, size: 18, color: Colors.grey.shade500),
                          tooltip: 'Remove from watchlist',
                          onPressed: onRemove,
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
