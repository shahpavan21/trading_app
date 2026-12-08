import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/constants/stock_universe.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/money_formatter.dart';
import '../models/order_record.dart';
import '../models/stock_tick.dart';
import '../services/market_data_feed.dart';
import '../services/portfolio_controller.dart';
import '../widgets/price_flash_badge.dart';
import 'order_confirmation_screen.dart';

class OrderTicketScreen extends StatefulWidget {
  final String initialSymbol;
  final OrderSide initialSide;
  final PortfolioController portfolio;
  final MarketDataFeed feed;

  const OrderTicketScreen({
    super.key,
    required this.initialSymbol,
    this.initialSide = OrderSide.buy,
    required this.portfolio,
    required this.feed,
  });

  @override
  State<OrderTicketScreen> createState() => _OrderTicketScreenState();
}

class _OrderTicketScreenState extends State<OrderTicketScreen> {
  late String _selectedSymbol;
  late OrderSide _side;
  late final TextEditingController _qtyController;
  String? _submissionError;

  @override
  void initState() {
    super.initState();
    _selectedSymbol = widget.initialSymbol;
    _side = widget.initialSide;
    _qtyController = TextEditingController(text: '1');
  }

  @override
  void dispose() {
    _qtyController.dispose();
    super.dispose();
  }

  int? _parseValidQuantity(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    final parsed = int.tryParse(trimmed);
    if (parsed == null || parsed <= 0) return null;
    return parsed;
  }

  String? _validateInput({
    required String rawQty,
    required Decimal ltp,
    required Decimal walletBalance,
    required int heldQuantity,
  }) {
    final trimmed = rawQty.trim();
    if (trimmed.isEmpty) {
      return 'Enter order quantity';
    }
    if (trimmed.contains('.')) {
      return 'Fractional shares are not supported; enter a whole number';
    }
    final qty = int.tryParse(trimmed);
    if (qty == null || qty <= 0) {
      return 'Quantity must be a positive integer greater than 0';
    }

    if (_side == OrderSide.buy) {
      final orderValue = (ltp * Decimal.fromInt(qty)).round(scale: 2);
      if (orderValue > walletBalance) {
        return 'Order value (${MoneyFormatter.inr(orderValue)}) exceeds available balance (${MoneyFormatter.inr(walletBalance)})';
      }
    } else {
      if (qty > heldQuantity) {
        return 'Cannot sell $qty shares; you currently hold $heldQuantity shares';
      }
    }
    return null;
  }

  Future<void> _submitOrder() async {
    setState(() => _submissionError = null);
    final qty = _parseValidQuantity(_qtyController.text);
    if (qty == null) return;

    try {
      final record = await widget.portfolio.placeMarketOrder(
        symbol: _selectedSymbol,
        side: _side,
        quantity: qty,
      );
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => OrderConfirmationScreen(record: record),
        ),
      );
    } on OrderExecutionException catch (e) {
      setState(() => _submissionError = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isBuy = _side == OrderSide.buy;
    final activeColor = isBuy ? AppTheme.accentBlue : AppTheme.lossRed;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Market Order Ticket'),
      ),
      body: ListenableBuilder(
        listenable: widget.portfolio,
        builder: (context, _) {
          final walletBalance = widget.portfolio.walletBalance;
          final holding = widget.portfolio.holdingFor(_selectedSymbol);
          final heldQty = holding?.quantity ?? 0;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Expanded(
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: _selectedSymbol,
                              isExpanded: true,
                              items: StockUniverse.stocks.map((s) {
                                return DropdownMenuItem(
                                  value: s.symbol,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(s.symbol,
                                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                                      Text(s.name,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(fontSize: 11, color: Colors.grey.shade400)),
                                    ],
                                  ),
                                );
                              }).toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() {
                                    _selectedSymbol = val;
                                    _submissionError = null;
                                  });
                                }
                              },
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        ValueListenableBuilder<StockTick>(
                          valueListenable: widget.feed.listenableFor(_selectedSymbol),
                          builder: (_, tick, __) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                PriceFlashBadge(tick: tick),
                                const SizedBox(height: 2),
                                Text(
                                  'LIVE NSE',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.grey.shade500,
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                SegmentedButton<OrderSide>(
                  segments: const [
                    ButtonSegment(
                      value: OrderSide.buy,
                      label: Text('BUY', style: TextStyle(fontWeight: FontWeight.w700)),
                      icon: Icon(Icons.arrow_upward, size: 18),
                    ),
                    ButtonSegment(
                      value: OrderSide.sell,
                      label: Text('SELL', style: TextStyle(fontWeight: FontWeight.w700)),
                      icon: Icon(Icons.arrow_downward, size: 18),
                    ),
                  ],
                  selected: {_side},
                  onSelectionChanged: (selection) {
                    setState(() {
                      _side = selection.first;
                      _submissionError = null;
                    });
                  },
                ),
                const SizedBox(height: 20),

                TextField(
                  controller: _qtyController,
                  keyboardType: const TextInputType.numberWithOptions(signed: false, decimal: false),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.\-]')),
                  ],
                  onChanged: (_) => setState(() => _submissionError = null),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                  decoration: InputDecoration(
                    labelText: 'Quantity (Shares)',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    suffixIcon: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (!isBuy && heldQty > 0)
                          TextButton(
                            onPressed: () {
                              _qtyController.text = heldQty.toString();
                              setState(() {});
                            },
                            child: Text('MAX ($heldQty)'),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                ValueListenableBuilder<StockTick>(
                  valueListenable: widget.feed.listenableFor(_selectedSymbol),
                  builder: (context, tick, _) {
                    final qty = _parseValidQuantity(_qtyController.text);
                    final estimatedValue = qty != null
                        ? (tick.ltp * Decimal.fromInt(qty)).round(scale: 2)
                        : Decimal.zero;

                    final validationError = _validateInput(
                      rawQty: _qtyController.text,
                      ltp: tick.ltp,
                      walletBalance: walletBalance,
                      heldQuantity: heldQty,
                    );

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              children: [
                                const _SummaryRow(
                                  label: 'Order Type',
                                  value: 'MARKET (Instant Execution)',
                                ),
                                const SizedBox(height: 10),
                                _SummaryRow(
                                  label: 'Current LTP',
                                  value: MoneyFormatter.inr(tick.ltp),
                                ),
                                const SizedBox(height: 10),
                                _SummaryRow(
                                  label: isBuy ? 'Available Margin' : 'Shares Held',
                                  value: isBuy ? MoneyFormatter.inr(walletBalance) : '$heldQty shares',
                                ),
                                const Divider(height: 22),
                                _SummaryRow(
                                  label: 'Projected Order Value',
                                  value: MoneyFormatter.inr(estimatedValue),
                                  isBold: true,
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (validationError != null) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppTheme.lossRed.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AppTheme.lossRed.withValues(alpha: 0.5)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.error_outline, color: AppTheme.lossRed, size: 18),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    validationError,
                                    style: const TextStyle(color: AppTheme.lossRed, fontSize: 13),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        if (_submissionError != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            _submissionError!,
                            style: const TextStyle(color: AppTheme.lossRed, fontSize: 13),
                          ),
                        ],
                        const SizedBox(height: 20),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: activeColor,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          onPressed: validationError == null ? _submitOrder : null,
                          child: Text(
                            '${isBuy ? 'BUY' : 'SELL'} $_selectedSymbol',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isBold;

  const _SummaryRow({
    required this.label,
    required this.value,
    this.isBold = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: isBold ? 14 : 13,
            fontWeight: isBold ? FontWeight.w700 : FontWeight.w400,
            color: isBold ? Colors.white : Colors.grey.shade400,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: isBold ? 16 : 13,
            fontWeight: isBold ? FontWeight.w700 : FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
