import 'package:flutter/material.dart';
import '../services/market_data_feed.dart';
import '../services/portfolio_controller.dart';
import 'holdings_screen.dart';
import 'market_screen.dart';
import 'watchlist_screen.dart';

class HomeShell extends StatefulWidget {
  final MarketDataFeed feed;
  final PortfolioController portfolio;

  const HomeShell({
    super.key,
    required this.feed,
    required this.portfolio,
  });

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final screens = [
      WatchlistScreen(portfolio: widget.portfolio, feed: widget.feed),
      MarketScreen(feed: widget.feed, portfolio: widget.portfolio),
      HoldingsScreen(portfolio: widget.portfolio, feed: widget.feed),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: screens,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (idx) => setState(() => _currentIndex = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.bookmark_outline),
            selectedIcon: Icon(Icons.bookmark),
            label: 'Watchlist',
          ),
          NavigationDestination(
            icon: Icon(Icons.show_chart),
            selectedIcon: Icon(Icons.candlestick_chart),
            label: 'Live Feed',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: Icon(Icons.account_balance_wallet),
            label: 'Holdings',
          ),
        ],
      ),
    );
  }
}
