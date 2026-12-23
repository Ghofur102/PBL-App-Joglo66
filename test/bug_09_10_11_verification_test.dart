import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pbl_app_joglo66/components/session_card.dart';
import 'package:pbl_app_joglo66/core/utils/currency_util.dart';
import 'package:pbl_app_joglo66/models/financial_reports_model.dart';
import 'package:pbl_app_joglo66/models/payments_model.dart';
import 'package:pbl_app_joglo66/router/app_router.dart';
import 'package:pbl_app_joglo66/screens/admin/booking_field/successful_payment_admin_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('BUG-11: Nominal parser & models', () {
    test('CurrencyUtil.tryParseAmount membedakan nol dan input rusak', () {
      expect(CurrencyUtil.tryParseAmount(150000), 150000.0);
      expect(CurrencyUtil.tryParseAmount('150000.00'), 150000.0);
      expect(CurrencyUtil.tryParseAmount(150000.0), 150000.0);
      expect(CurrencyUtil.tryParseAmount(0), 0.0);
      expect(CurrencyUtil.tryParseAmount('0.00'), 0.0);
      expect(CurrencyUtil.tryParseAmount('invalid'), isNull);
      expect(CurrencyUtil.tryParseAmount(''), isNull);
      expect(CurrencyUtil.tryParseAmount(null), isNull);
    });

    test('Payment.fromJson memparsing integer, string desimal, dan double', () {
      for (final dynamic rawAmount in [150000, '150000.00', 150000.0]) {
        final payment = Payment.fromJson({
          'id': 1,
          'fk_booking_id': 10,
          'amount': rawAmount,
        });
        expect(payment.amount, 150000);
      }
    });

    test('FinancialReport.fromJson memparsing integer, string desimal, dan double', () {
      for (final dynamic rawIncome in [150000, '150000.00', 150000.0]) {
        final report = FinancialReport.fromJson({
          'id': 1,
          'fk_field_id': 2,
          'year': 2026,
          'month': 12,
          'total_income': rawIncome,
          'total_expense': '50000.00',
          'net_profit': 100000.0,
        });
        expect(report.totalIncome, 150000);
        expect(report.totalExpense, 50000);
        expect(report.netProfit, 100000);
      }
    });

    testWidgets('SessionCard menampilkan Rp 150.000 untuk int, string desimal, dan double', (tester) async {
      for (final dynamic rawPrice in [150000, '150000.00', 150000.0]) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SessionCard(
                fieldName: 'Lapangan A',
                session: {
                  'id': 1,
                  'play_date': '2026-12-23',
                  'start_time': '10:00',
                  'end_time': '11:00',
                  'status': 'active',
                  'price': rawPrice,
                },
              ),
            ),
          ),
        );
        expect(find.text('Rp 150.000'), findsOneWidget);
      }
    });
  });

  group('BUG-09: SuccessfulPaymentAdminScreen tanpa transaksi', () {
    testWidgets('tidak menampilkan pesan sukses saat isSuccess null', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: SuccessfulPaymentAdminScreen(),
        ),
      );

      expect(find.text('Transaksi Sukses'), findsNothing);
      expect(find.text('Pembayaran Berhasil!'), findsNothing);
      expect(find.text('Status Belum Tersedia'), findsOneWidget);
      expect(find.text('Kembali ke Daftar Booking'), findsOneWidget);
    });

    testWidgets('menampilkan status sukses dan gagal secara eksplisit', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: SuccessfulPaymentAdminScreen(
            isSuccess: true,
            message: 'Pembayaran lunas.',
          ),
        ),
      );
      expect(find.text('Transaksi Sukses'), findsOneWidget);
      expect(find.text('Pembayaran Berhasil!'), findsOneWidget);

      await tester.pumpWidget(
        const MaterialApp(
          home: SuccessfulPaymentAdminScreen(
            isSuccess: false,
            message: 'Pembayaran ditolak.',
          ),
        ),
      );
      expect(find.text('Transaksi Gagal'), findsOneWidget);
      expect(find.text('Pembayaran Gagal'), findsOneWidget);
    });
  });

  group('BUG-10: Direct URL navigation without state.extra', () {
    testWidgets('membuka /admin/form-input-booking dan /admin/payment-details tanpa extra tidak crash', (tester) async {
      SharedPreferences.setMockInitialValues({
        'auth_token': 'dummy_token',
        'user_role': 'admin',
      });
      await authService.checkLoginStatus();

      await tester.pumpWidget(MaterialApp.router(routerConfig: appRouter));
      await tester.pumpAndSettle();

      appRouter.go('/admin/form-input-booking');
      await tester.pumpAndSettle();
      expect(find.text('Data Slot Belum Dipilih'), findsNWidgets(2));
      expect(find.text('Pilih Slot Lapangan'), findsOneWidget);

      appRouter.go('/admin/payment-details');
      await tester.pumpAndSettle();
      expect(find.text('Detail Pembayaran Tidak Tersedia'), findsNWidgets(2));
      expect(find.text('Kembali ke Daftar Booking'), findsOneWidget);

      appRouter.go('/admin/payment-status');
      await tester.pumpAndSettle();
      expect(find.text('Transaksi Sukses'), findsNothing);
      expect(find.text('Status Belum Tersedia'), findsOneWidget);
    });
  });
}
