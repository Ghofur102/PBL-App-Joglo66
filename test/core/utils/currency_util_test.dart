import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pbl_app_joglo66/core/utils/currency_util.dart'; // Sesuaikan nama package dengan 'name:' di pubspec.yaml Anda

void main() {
  group('CurrencyUtil.toRupiah', () {
    test('memformat nilai null menjadi Rp 0', () {
      expect(CurrencyUtil.toRupiah(null), 'Rp 0');
    });

    test('memformat integer dengan benar (tanpa desimal)', () {
      expect(CurrencyUtil.toRupiah(0), 'Rp 0');
      expect(CurrencyUtil.toRupiah(500), 'Rp 500');
      expect(CurrencyUtil.toRupiah(15000), 'Rp 15.000');
      expect(CurrencyUtil.toRupiah(15000.0), 'Rp 15.000');
      expect(CurrencyUtil.toRupiah(1500000), 'Rp 1.500.000');
      expect(CurrencyUtil.toRupiah(-50000), '-Rp 50.000');
    });

    test('memformat desimal (ada sen) dengan 2 angka di belakang koma tanpa dibulatkan', () {
      expect(CurrencyUtil.toRupiah(15000.4), 'Rp 15.000,40');
      expect(CurrencyUtil.toRupiah(15000.5), 'Rp 15.000,50');
      expect(CurrencyUtil.toRupiah(15000.99), 'Rp 15.000,99');
      expect(CurrencyUtil.toRupiah(100000.25), 'Rp 100.000,25');
    });

    test('memformat tipe String (integer, desimal, dan tidak valid)', () {
      expect(CurrencyUtil.toRupiah('25000'), 'Rp 25.000');
      expect(CurrencyUtil.toRupiah('25000.75'), 'Rp 25.000,75');
      expect(CurrencyUtil.toRupiah('25000.20'), 'Rp 25.000,20');
      expect(CurrencyUtil.toRupiah('bukan_angka'), 'Rp 0');
    });
  });

  group('CurrencyUtil.toDotFormat', () {
    test('memformat nilai null menjadi 0', () {
      expect(CurrencyUtil.toDotFormat(null), '0');
    });

    test('memformat integer dengan benar (tanpa desimal)', () {
      expect(CurrencyUtil.toDotFormat(0), '0');
      expect(CurrencyUtil.toDotFormat(15000), '15.000');
      expect(CurrencyUtil.toDotFormat(15000.0), '15.000');
      expect(CurrencyUtil.toDotFormat(2500000), '2.500.000');
    });

    test('memformat desimal (ada sen) dengan 2 angka di belakang koma tanpa dibulatkan', () {
      expect(CurrencyUtil.toDotFormat(15000.49), '15.000,49');
      expect(CurrencyUtil.toDotFormat(15000.50), '15.000,50');
      expect(CurrencyUtil.toDotFormat(125000.80), '125.000,80');
    });

    test('memformat tipe String (integer, desimal, dan tidak valid)', () {
      expect(CurrencyUtil.toDotFormat('100000'), '100.000');
      expect(CurrencyUtil.toDotFormat('100000.6'), '100.000,60');
      expect(CurrencyUtil.toDotFormat('invalid'), '0');
    });
  });

  group('CurrencyInputFormatter', () {
    late CurrencyInputFormatter formatter;

    setUp(() {
      formatter = CurrencyInputFormatter();
    });

    test('mengembalikan newValue jika selection baseOffset adalah 0', () {
      const oldValue = TextEditingValue(text: '1.000');
      const newValue = TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );

      final result = formatter.formatEditUpdate(oldValue, newValue);
      expect(result, newValue);
    });

    test('mengembalikan string kosong jika input hanya berisi karakter non-angka', () {
      const oldValue = TextEditingValue(text: '');
      const newValue = TextEditingValue(
        text: 'abc!@#',
        selection: TextSelection.collapsed(offset: 6),
      );

      final result = formatter.formatEditUpdate(oldValue, newValue);
      expect(result.text, '');
      expect(result.selection.baseOffset, 0);
    });

    test('memformat input angka dengan pemisah ribuan dan menempatkan kursor di akhir', () {
      const oldValue = TextEditingValue(text: '');
      const newValue = TextEditingValue(
        text: '1500000',
        selection: TextSelection.collapsed(offset: 7),
      );

      final result = formatter.formatEditUpdate(oldValue, newValue);
      expect(result.text, '1.500.000');
      expect(result.selection.baseOffset, '1.500.000'.length);
    });

    test('menghapus karakter non-angka termasuk titik/koma sebelum memformat', () {
      const oldValue = TextEditingValue(text: '15.000');
      const newValue = TextEditingValue(
        text: 'Rp 15.000a',
        selection: TextSelection.collapsed(offset: 10),
      );

      final result = formatter.formatEditUpdate(oldValue, newValue);
      expect(result.text, '15.000');
      expect(result.selection.baseOffset, '15.000'.length);
    });
  });
}
