import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

class CurrencyUtil {
  static final NumberFormat _currencyFormatter = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  static final NumberFormat _dotFormatter = NumberFormat('#,##0', 'id_ID');

  /// Parses a dynamic API nominal (int, double, or numeric string) into a double.
  /// Returns null when the input is null, empty, or not a valid number so callers
  /// can distinguish malformed data from a legitimate zero.
  static double? tryParseAmount(dynamic amount) {
    if (amount == null) return null;
    if (amount is num) {
      return amount.isFinite ? amount.toDouble() : null;
    }
    final String trimmed = amount.toString().trim();
    if (trimmed.isEmpty) return null;
    final double? parsed = double.tryParse(trimmed);
    if (parsed == null || !parsed.isFinite) return null;
    return parsed;
  }

  /// Parses a dynamic API nominal into an integer amount, returning [fallback]
  /// if the input cannot be parsed.
  static int parseIntAmount(dynamic amount, {int fallback = 0}) {
    final double? parsed = tryParseAmount(amount);
    return parsed != null ? parsed.round() : fallback;
  }

  static String toRupiah(dynamic amount) {
    final double value = tryParseAmount(amount) ?? 0;
    if (value % 1 != 0) {
      return NumberFormat.currency(
        locale: 'id_ID',
        symbol: 'Rp ',
        decimalDigits: 2,
      ).format(value);
    }
    return _currencyFormatter.format(value.toInt());
  }

  static String toDotFormat(dynamic amount) {
    final double value = tryParseAmount(amount) ?? 0;
    if (value % 1 != 0) {
      return NumberFormat('#,##0.00', 'id_ID').format(value);
    }
    return _dotFormatter.format(value.toInt());
  }
}

class CurrencyInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.selection.baseOffset == 0) {
      return newValue;
    }

    final String cleanString = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');

    if (cleanString.isEmpty) {
      return newValue.copyWith(
        text: '',
        selection: const TextSelection.collapsed(offset: 0),
      );
    }

    final int value = int.parse(cleanString);
    final String formattedText = NumberFormat('#,##0', 'id_ID').format(value);

    return newValue.copyWith(
      text: formattedText,
      selection: TextSelection.collapsed(offset: formattedText.length),
    );
  }
}
