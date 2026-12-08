import 'package:decimal/decimal.dart';
import 'package:intl/intl.dart';

class MoneyFormatter {
  static final NumberFormat _inrFormat = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );

  static final NumberFormat _plainDecimal = NumberFormat('#,##,##0.00', 'en_IN');

  /// Formats a Decimal into Indian Rupee format (e.g., ₹1,25,430.50)
  static String inr(Decimal value) {
    final rounded = value.round(scale: 2);
    return _inrFormat.format(rounded.toDouble());
  }

  /// Formats a Decimal without currency symbol (e.g., 1,295.50)
  static String price(Decimal value) {
    final rounded = value.round(scale: 2);
    return _plainDecimal.format(rounded.toDouble());
  }

  /// Formats signed P&L or change (e.g., +₹1,240.00 or -₹320.50)
  static String signedInr(Decimal value) {
    final rounded = value.round(scale: 2);
    if (rounded > Decimal.zero) {
      return '+${_inrFormat.format(rounded.toDouble())}';
    } else if (rounded < Decimal.zero) {
      return '-${_inrFormat.format(rounded.abs().toDouble())}';
    }
    return _inrFormat.format(0);
  }

  /// Formats signed percentage (e.g., +1.45% or -0.82%)
  static String signedPercent(Decimal value) {
    final rounded = value.round(scale: 2);
    final sign = rounded > Decimal.zero ? '+' : '';
    return '$sign${rounded.toStringAsFixed(2)}%';
  }

  /// Helper for exact decimal division rounded to 4 decimal places
  static Decimal divide(Decimal numerator, Decimal denominator) {
    if (denominator == Decimal.zero) return Decimal.zero;
    return (numerator / denominator).toDecimal(scaleOnInfinitePrecision: 4);
  }
}
