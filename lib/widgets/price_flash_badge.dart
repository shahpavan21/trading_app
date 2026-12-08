import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/money_formatter.dart';
import '../models/stock_tick.dart';

/// Isolated stateful badge that briefly flashes green (up) or red (down)
/// whenever a new tick sequence arrives, without triggering parent rebuilds.
class PriceFlashBadge extends StatefulWidget {
  final StockTick tick;
  final TextStyle? textStyle;

  const PriceFlashBadge({
    super.key,
    required this.tick,
    this.textStyle,
  });

  @override
  State<PriceFlashBadge> createState() => _PriceFlashBadgeState();
}

class _PriceFlashBadgeState extends State<PriceFlashBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Color _flashColor = Colors.transparent;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );
  }

  @override
  void didUpdateWidget(covariant PriceFlashBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.tick.sequence != oldWidget.tick.sequence) {
      if (widget.tick.direction == TickDirection.up) {
        _flashColor = AppTheme.gainGreen.withValues(alpha: 0.35);
        _controller.forward(from: 0);
      } else if (widget.tick.direction == TickDirection.down) {
        _flashColor = AppTheme.lossRed.withValues(alpha: 0.35);
        _controller.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isPositive = widget.tick.change >= Decimal.zero;
    final textColor = isPositive ? AppTheme.gainGreen : AppTheme.lossRed;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final bg = Color.lerp(_flashColor, Colors.transparent, _controller.value);
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(6),
          ),
          child: child,
        );
      },
      child: Text(
        '₹${MoneyFormatter.price(widget.tick.ltp)}',
        style: (widget.textStyle ??
                const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  fontFeatures: [FontFeature.tabularFigures()],
                ))
            .copyWith(color: textColor),
      ),
    );
  }
}
