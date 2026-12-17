import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

class CurrencyUtil {
  static final NumberFormat _currencyFormatter = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  static final NumberFormat _dotFormatter = NumberFormat('#,##0', 'id_ID');

  static String toRupiah(dynamic amount) {
    if (amount == null) return 'Rp 0';
    final double value = amount is num
        ? amount.toDouble()
        : double.tryParse(amount.toString()) ?? 0;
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
    if (amount == null) return '0';
    final double value = amount is num
        ? amount.toDouble()
        : double.tryParse(amount.toString()) ?? 0;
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
