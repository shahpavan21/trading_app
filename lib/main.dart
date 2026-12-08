import 'package:flutter/material.dart';
import 'core/theme/app_theme.dart';
import 'screens/home_shell.dart';
import 'services/market_data_feed.dart';
import 'services/portfolio_controller.dart';
import 'services/storage_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final storage = await StorageService.init();
  final feed = MarketDataFeed();
  final portfolio = PortfolioController(storage: storage, feed: feed);

  runApp(TradingApp021(feed: feed, portfolio: portfolio));
}

class TradingApp021 extends StatelessWidget {
  final MarketDataFeed feed;
  final PortfolioController portfolio;

  const TradingApp021({
    super.key,
    required this.feed,
    required this.portfolio,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '021 Trading',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: HomeShell(feed: feed, portfolio: portfolio),
    );
  }
}
