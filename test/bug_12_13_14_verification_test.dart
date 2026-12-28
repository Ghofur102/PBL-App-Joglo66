import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pbl_app_joglo66/components/attribute_card.dart';
import 'package:pbl_app_joglo66/components/booking_card.dart';
import 'package:pbl_app_joglo66/models/attributes_model.dart';
import 'package:pbl_app_joglo66/models/booking_attributes_model.dart';
import 'package:pbl_app_joglo66/models/booking_details_model.dart';
import 'package:pbl_app_joglo66/models/bookings_reschedule_model.dart';
import 'package:pbl_app_joglo66/models/employee_salaries_model.dart';
import 'package:pbl_app_joglo66/models/employees_model.dart';
import 'package:pbl_app_joglo66/models/expenses_model.dart';
import 'package:pbl_app_joglo66/models/field_prices_model.dart';
import 'package:pbl_app_joglo66/models/transaksi_harian.dart';

void main() {
  group('BUG-12: BookingCard & BookingDetail nominal parsing', () {
    testWidgets('BookingCard menampilkan harga dan sisa tagihan untuk int, string desimal, dan double', (tester) async {
      for (final dynamic rawPrice in [150000, '150000.00', 150000.0]) {
        final dynamic remainingVal = rawPrice is String ? '100000.00' : (rawPrice is double ? 100000.0 : 100000);
        final dynamic paidVal = rawPrice is String ? '50000.00' : (rawPrice is double ? 50000.0 : 50000);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: BookingCard(
                onTap: () {},
                booking: {
                  'date': '28',
                  'month': 'DES',
                  'title': 'Tim A',
                  'description': 'Lapangan 1',
                  'time': '10:00 - 11:00',
                  'status': 'active',
                  'price': rawPrice,
                  'total_paid': paidVal,
                  'remaining_payment': remainingVal,
                  'refund_amount': 0,
                },
              ),
            ),
          ),
        );

        expect(find.text('Rp 150.000'), findsOneWidget, reason: 'Failed for $rawPrice');
        expect(find.text('Sisa Tagihan: Rp 100.000'), findsOneWidget);
      }
    });

    testWidgets('BookingCard regresi: lunas, belum lunas, dan dibatalkan dengan string desimal', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                BookingCard(
                  onTap: () {},
                  booking: {
                    'date': '28',
                    'month': 'DES',
                    'title': 'Tim Lunas',
                    'description': 'Lapangan 1',
                    'time': '08:00 - 09:00',
                    'status': 'active',
                    'price': '150000.00',
                    'total_paid': '150000.00',
                    'remaining_payment': '0.00',
                    'refund_amount': '0.00',
                  },
                ),
                BookingCard(
                  onTap: () {},
                  booking: {
                    'date': '28',
                    'month': 'DES',
                    'title': 'Tim Batal',
                    'description': 'Lapangan 1',
                    'time': '09:00 - 10:00',
                    'status': 'cancelled',
                    'price': '150000.00',
                    'total_paid': '50000.00',
                    'remaining_payment': '0.00',
                    'refund_amount': '50000.00',
                  },
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Sudah Dibayar: Rp 150.000'), findsOneWidget);
      expect(find.text('Refund: Rp 50.000'), findsOneWidget);
    });

    test('BookingDetail.fromJson memparsing int, string desimal, dan double', () {
      for (final dynamic rawPrice in [150000, '150000.00', 150000.0]) {
        final detail = BookingDetail.fromJson({
          'id': 1,
          'fk_booking_id': 2,
          'start_play_time': '10:00:00',
          'end_play_time': '11:00:00',
          'play_date': '2026-12-28',
          'price': rawPrice,
          'status': 'active',
        });
        expect(detail.price, 150000);
      }
    });
  });

  group('BUG-13: AttributeCard nominal parsing', () {
    testWidgets('AttributeCard menampilkan Rp 150.000 / jam untuk int, string desimal, dan double', (tester) async {
      for (final dynamic rawPrice in [150000, '150000.00', 150000.0]) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: AttributeCard(
                item: {
                  'name': 'Rompi',
                  'type': 'rompi',
                  'stock': 10,
                  'price_hour': rawPrice,
                  'status': 'active',
                },
                onEdit: () {},
                onDelete: () {},
                onTap: () {},
              ),
            ),
          ),
        );

        expect(find.text('Harga: Rp 150.000 / jam'), findsOneWidget);
      }
    });

    testWidgets('AttributeCard regresi: nilai nol tetap Rp 0 / jam dan tarif baru tampil benar', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                AttributeCard(
                  item: {
                    'name': 'Rompi Gratis',
                    'type': 'rompi',
                    'stock': 5,
                    'price_hour': '0.00',
                    'status': 'active',
                  },
                  onEdit: () {},
                  onDelete: () {},
                  onTap: () {},
                ),
                AttributeCard(
                  item: {
                    'name': 'Rompi Baru',
                    'type': 'rompi',
                    'stock': 5,
                    'price_hour': '200000.00',
                    'status': 'active',
                  },
                  onEdit: () {},
                  onDelete: () {},
                  onTap: () {},
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Harga: Rp 0 / jam'), findsOneWidget);
      expect(find.text('Harga: Rp 200.000 / jam'), findsOneWidget);
    });
  });

  group('BUG-14: Expense.fromJson nominal parsing & validasi data rusak', () {
    test('Expense.fromJson memparsing int, string desimal, dan double menjadi 150000', () {
      for (final dynamic rawAmount in [150000, '150000.00', 150000.0]) {
        final expense = Expense.fromJson({
          'id': 1,
          'fk_field_id': 1,
          'fk_user_id': 1,
          'category': 'Operasional',
          'amount': rawAmount,
          'expense_date': '2026-12-28',
          'proof_photo': '',
        });
        expect(expense.amount, 150000);
        expect(expense.isAmountValid, isTrue);
      }
    });

    test('Expense.fromJson membedakan pengeluaran Rp 0 yang valid dari input kosong atau rusak', () {
      final zeroInt = Expense.fromJson({
        'id': 1,
        'fk_field_id': 1,
        'fk_user_id': 1,
        'category': 'Operasional',
        'amount': 0,
        'expense_date': '2026-12-28',
        'proof_photo': '',
      });
      final zeroDecimal = Expense.fromJson({
        'id': 2,
        'fk_field_id': 1,
        'fk_user_id': 1,
        'category': 'Operasional',
        'amount': '0.00',
        'expense_date': '2026-12-28',
        'proof_photo': '',
      });

      expect(zeroInt.amount, 0);
      expect(zeroInt.isAmountValid, isTrue);
      expect(zeroDecimal.amount, 0);
      expect(zeroDecimal.isAmountValid, isTrue);

      for (final dynamic broken in ['', null, 'abc', 'not-a-number']) {
        final brokenExpense = Expense.fromJson({
          'id': 3,
          'fk_field_id': 1,
          'fk_user_id': 1,
          'category': 'Operasional',
          'amount': broken,
          'expense_date': '2026-12-28',
          'proof_photo': '',
        });
        expect(brokenExpense.amount, 0);
        expect(brokenExpense.isAmountValid, isFalse);
      }
    });
  });

  group('Audit model nominal lain dengan string desimal & double', () {
    test('Attribute, BookingAttribute, Employee, EmployeeSalary, FieldPrice, TransaksiHarian, BookingReschedule', () {
      for (final dynamic raw in [150000, '150000.00', 150000.0]) {
        final attr = Attribute.fromJson({
          'id': 1,
          'fk_field_id': 1,
          'name': 'Rompi',
          'type': 'rompi',
          'stock': 10,
          'price_hour': raw,
        });
        expect(attr.priceHour, 150000);

        final ba = BookingAttribute.fromJson({
          'id': 1,
          'fk_booking_id': 1,
          'fk_attribute_id': 1,
          'quantity': 1,
          'price': raw,
          'total': raw,
          'transaction_date': '2026-12-28',
          'duration_hours': 1,
        });
        expect(ba.price, 150000);
        expect(ba.total, 150000);

        final emp = Employee.fromJson({
          'id': 1,
          'fk_user_id': 1,
          'name': 'Budi',
          'base_salary': raw,
        });
        expect(emp.baseSalary, 150000);

        final sal = EmployeeSalary.fromJson({
          'id': 1,
          'fk_employee_id': 1,
          'fk_expense_id': 1,
          'amount_paid': raw,
          'bonus': raw,
          'deduction': '10000.00',
        });
        expect(sal.amountPaid, 150000);
        expect(sal.bonus, 150000);
        expect(sal.deduction, 10000);

        final fp = FieldPrice.fromJson({
          'id': 1,
          'fk_field_id': 1,
          'price': raw,
        });
        expect(fp.price, 150000);

        final th = TransaksiHarian.fromJson({
          'id': 1,
          'amount': raw,
        });
        expect(th.nominal, 150000);

        final br = BookingReschedule.fromJson({
          'id': 1,
          'fk_booking_detail_id': 1,
          'old_date': '2026-12-28',
          'new_price': raw,
        });
        expect(br.newPrice, 150000);
      }
    });
  });
}
