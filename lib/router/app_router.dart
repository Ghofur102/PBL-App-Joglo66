import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:pbl_app_joglo66/components/custom_bottom_nav_page.dart';
import 'package:pbl_app_joglo66/router/protected_route.dart';
import 'package:pbl_app_joglo66/screens/admin/attribute_booking/history_attribute_booking_admin_screen.dart';
import 'package:pbl_app_joglo66/screens/admin/attribute_field/add_attribute_admin_screen.dart';
import 'package:pbl_app_joglo66/screens/admin/attribute_field/list_attribute_admin_screen.dart';
import 'package:pbl_app_joglo66/screens/admin/booking_field/booking_details_admin_screen.dart';
import 'package:pbl_app_joglo66/screens/admin/booking_field/change_booking_admin_screen.dart';
import 'package:pbl_app_joglo66/screens/admin/booking_field/check_slot_availability_admin_screen.dart';
import 'package:pbl_app_joglo66/screens/admin/booking_field/form_input_booking_admin_screen.dart';
import 'package:pbl_app_joglo66/screens/admin/booking_field/list_booking_admin_screen.dart';
import 'package:pbl_app_joglo66/screens/admin/booking_field/list_closed_booking_admin_screen.dart';
import 'package:pbl_app_joglo66/screens/admin/booking_field/payment_details_admin_screen.dart';
import 'package:pbl_app_joglo66/screens/admin/booking_field/successful_payment_admin_screen.dart';
import 'package:pbl_app_joglo66/screens/admin/dashboard_admin_screen.dart';
import 'package:pbl_app_joglo66/screens/admin/expense_field/add_expense_admin_screen.dart';
import 'package:pbl_app_joglo66/screens/admin/expense_field/detail_expense_admin_screen.dart';
import 'package:pbl_app_joglo66/screens/admin/expense_field/edit_expense_admin_screen.dart';
import 'package:pbl_app_joglo66/screens/admin/expense_field/list_expense_admin_screen.dart';
import 'package:pbl_app_joglo66/screens/admin/field/field_details_admin_screen.dart';
import 'package:pbl_app_joglo66/screens/admin/field/form_close_field_admin_screen.dart';
import 'package:pbl_app_joglo66/screens/admin/field/form_edit_field_admin_screen.dart';
import 'package:pbl_app_joglo66/screens/admin/field/list_field_admin_screen.dart';
import 'package:pbl_app_joglo66/screens/admin/profile_admin_screen.dart';
import 'package:pbl_app_joglo66/screens/auth/login_auth_screen.dart';
import 'package:pbl_app_joglo66/screens/monthly_report_screen.dart';
import 'package:pbl_app_joglo66/screens/notification/notification_list_screen.dart';
import 'package:pbl_app_joglo66/screens/owner/dashboard_owner_screen.dart';
import 'package:pbl_app_joglo66/screens/owner/employee/employee_list_owner_screen.dart';
import 'package:pbl_app_joglo66/screens/owner/field/owner_field_list_screen.dart';
import 'package:pbl_app_joglo66/screens/treasurer/dashboard_treasurer_screen.dart';
import 'package:pbl_app_joglo66/screens/treasurer/salary/salary_form_treasurer_screen.dart';
import 'package:pbl_app_joglo66/services/auth_service.dart';
import 'package:pbl_app_joglo66/services/api_client.dart';

final authService = AuthService();

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>();
final GlobalKey<NavigatorState> _shellNavigatorKey =
    GlobalKey<NavigatorState>();

const List<String> _adminWorkerRoles = ['admin', 'worker'];
const List<String> _allManagementRoles = [
  'owner',
  'treasurer',
  'admin',
  'worker',
];

final GoRouter appRouter = (() {
  ApiClient.onUnauthorized = authService.clearLocalSession;
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/login',
    refreshListenable: authService,
    redirect: (context, state) {
      final bool loggedIn = authService.isLoggedIn;
      final String currentRole = authService.role;
      final String location = state.uri.toString();
      final bool isGoingToAuth = location == '/login';

      if (!loggedIn) {
        return isGoingToAuth ? null : '/login';
      }

      if (loggedIn && isGoingToAuth) {
        if (currentRole == 'owner') return '/owner/dashboard';
        if (currentRole == 'treasurer') return '/treasurer/dashboard';
        return '/admin/dashboard';
      }

      final bool isGoingToAdmin = location.startsWith('/admin');
      final bool isGoingToOwner = location.startsWith('/owner');
      final bool isGoingToTreasurer = location.startsWith('/treasurer');
      final bool isGlobalRoute = location.startsWith('/laporan-bulanan');

      if (isGlobalRoute) {
        return null;
      }

      if (currentRole == 'treasurer' && !isGoingToTreasurer) {
        return '/treasurer/dashboard';
      }

      if (currentRole == 'owner' && !isGoingToOwner) {
        return '/owner/dashboard';
      }

      if ((currentRole == 'admin' || currentRole == 'worker') &&
          !isGoingToAdmin) {
        return '/admin/dashboard';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const LoginAuthScreen(),
      ),
      ShellRoute(
        navigatorKey: _shellNavigatorKey,
        builder: (context, state, child) {
          return CustomBottomNavPage(
            currentRole: authService.role,
            child: child,
          );
        },
        routes: [
          GoRoute(
            path: '/admin/dashboard',
            builder: (context, state) => ProtectedRoute(
              allowedRoles: _adminWorkerRoles,
              currentRole: authService.role,
              child: const DashboardAdminScreen(),
            ),
          ),
          GoRoute(
            path: '/admin/list-field',
            builder: (context, state) => ProtectedRoute(
              allowedRoles: _adminWorkerRoles,
              currentRole: authService.role,
              child: const ListFieldAdminScreen(),
            ),
          ),
          GoRoute(
            path: '/admin/list-booking',
            builder: (context, state) => ProtectedRoute(
              allowedRoles: _adminWorkerRoles,
              currentRole: authService.role,
              child: const ListBookingAdminScreen(),
            ),
          ),
          GoRoute(
            path: '/admin/notifications',
            builder: (context, state) => ProtectedRoute(
              allowedRoles: _adminWorkerRoles,
              currentRole: authService.role,
              child: const NotificationListScreen(role: 'worker'),
            ),
          ),
          GoRoute(
            path: '/admin/profile',
            builder: (context, state) => ProtectedRoute(
              allowedRoles: _allManagementRoles,
              currentRole: authService.role,
              child: const ProfileAdminScreen(),
            ),
          ),
          GoRoute(
            path: '/admin/list-attribute',
            builder: (context, state) => ProtectedRoute(
              allowedRoles: _adminWorkerRoles,
              currentRole: authService.role,
              child: const ListAttributeAdminScreen(),
            ),
          ),
          GoRoute(
            path: '/admin/add-attribute',
            builder: (context, state) => ProtectedRoute(
              allowedRoles: _adminWorkerRoles,
              currentRole: authService.role,
              child: const AddAttributeAdminScreen(),
            ),
          ),
          GoRoute(
            path: '/admin/history-rent-attribute',
            builder: (context, state) => ProtectedRoute(
              allowedRoles: _adminWorkerRoles,
              currentRole: authService.role,
              child: const HistoryAttributeBookingAdminScreen(),
            ),
          ),
          GoRoute(
            path: '/admin/list-expense-field',
            builder: (context, state) => ProtectedRoute(
              allowedRoles: _adminWorkerRoles,
              currentRole: authService.role,
              child: const ListExpenseAdminScreen(),
            ),
          ),
          GoRoute(
            path: '/admin/add-expense-field',
            builder: (context, state) => ProtectedRoute(
              allowedRoles: _adminWorkerRoles,
              currentRole: authService.role,
              child: const AddExpenseAdminScreen(),
            ),
          ),
          GoRoute(
            path: '/admin/detail-expense-field',
            builder: (context, state) {
              final extra = state.extra as Map<String, dynamic>? ?? {};
              return ProtectedRoute(
                allowedRoles: _adminWorkerRoles,
                currentRole: authService.role,
                child: DetailExpenseAdminScreen(expenseData: extra),
              );
            },
          ),
          GoRoute(
            path: '/admin/edit-expense-field',
            builder: (context, state) {
              final extra = state.extra as Map<String, dynamic>? ?? {};
              return ProtectedRoute(
                allowedRoles: _adminWorkerRoles,
                currentRole: authService.role,
                child: EditExpenseAdminScreen(expenseData: extra),
              );
            },
          ),
          GoRoute(
            path: '/owner/dashboard',
            builder: (context, state) => ProtectedRoute(
              allowedRoles: const ['owner'],
              currentRole: authService.role,
              child: const DashboardOwnerScreen(),
            ),
          ),
          GoRoute(
            path: '/treasurer/dashboard',
            builder: (context, state) => ProtectedRoute(
              allowedRoles: const ['treasurer'],
              currentRole: authService.role,
              child: const DashboardTreasurerScreen(),
            ),
          ),
          GoRoute(
            path: '/treasurer/gaji',
            builder: (context, state) => ProtectedRoute(
              allowedRoles: const ['treasurer'],
              currentRole: authService.role,
              child: const SalaryFormTreasurerScreen(),
            ),
          ),
        ],
      ),
      GoRoute(
        path: '/owner/notifications',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => ProtectedRoute(
          allowedRoles: const ['owner'],
          currentRole: authService.role,
          child: const NotificationListScreen(role: 'owner'),
        ),
      ),
      GoRoute(
        path: '/owner/karyawan',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => ProtectedRoute(
          allowedRoles: const ['owner'],
          currentRole: authService.role,
          child: const EmployeeListOwnerScreen(),
        ),
      ),
      GoRoute(
        path: '/owner/fields',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => ProtectedRoute(
          allowedRoles: const ['owner'],
          currentRole: authService.role,
          child: const OwnerFieldListScreen(),
        ),
      ),
      GoRoute(
        path: '/laporan-bulanan',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => ProtectedRoute(
          allowedRoles: _allManagementRoles,
          currentRole: authService.role,
          child: const MonthlyReportScreen(),
        ),
      ),
      GoRoute(
        path: '/admin/check-availability',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => ProtectedRoute(
          allowedRoles: _adminWorkerRoles,
          currentRole: authService.role,
          child: const CheckSlotAvailabilityAdminScreen(),
        ),
      ),
      GoRoute(
        path: '/admin/field-details/:field_id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final String currentFieldId = state.pathParameters['field_id']!;
          return ProtectedRoute(
            allowedRoles: _adminWorkerRoles,
            currentRole: authService.role,
            child: FieldDetailsAdminScreen(fieldId: currentFieldId),
          );
        },
      ),
      GoRoute(
        path: '/admin/edit-field-details/:field_id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final String currentFieldId = state.pathParameters['field_id']!;
          return ProtectedRoute(
            allowedRoles: _adminWorkerRoles,
            currentRole: authService.role,
            child: FormEditFieldAdminScreen(fieldId: currentFieldId),
          );
        },
      ),
      GoRoute(
        path: '/admin/close-field/:field_id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final String currentFieldId = state.pathParameters['field_id']!;
          return ProtectedRoute(
            allowedRoles: _adminWorkerRoles,
            currentRole: authService.role,
            child: FormCloseFieldAdminScreen(fieldId: currentFieldId),
          );
        },
      ),
      GoRoute(
        path: '/admin/list-closed-booking',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => ProtectedRoute(
          allowedRoles: _adminWorkerRoles,
          currentRole: authService.role,
          child: const ListClosedBookingAdminScreen(),
        ),
      ),
      GoRoute(
        path: '/admin/form-input-booking',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final extra = state.extra is Map<String, dynamic>
              ? state.extra as Map<String, dynamic>
              : null;
          final bool isValid = extra != null &&
              extra['nameField'] is String &&
              extra['fieldId'] is int &&
              extra['selectedDate'] is DateTime &&
              extra['hours'] is String &&
              extra['duration'] is int &&
              extra['fieldPrice'] is int;
          return ProtectedRoute(
            allowedRoles: _adminWorkerRoles,
            currentRole: authService.role,
            child: isValid
                ? FormInputBookingAdminScreen(
                    nameField: extra['nameField'] as String,
                    fieldId: extra['fieldId'] as int,
                    selectedDate: extra['selectedDate'] as DateTime,
                    hours: extra['hours'] as String,
                    duration: extra['duration'] as int,
                    fieldPrice: extra['fieldPrice'] as int,
                  )
                : const _MissingRouteDataScreen(
                    title: 'Data Slot Belum Dipilih',
                    message:
                        'Data lapangan dan jam bermain tidak ditemukan. Silakan pilih slot terlebih dahulu.',
                    buttonLabel: 'Pilih Slot Lapangan',
                    fallbackRoute: '/admin/check-availability',
                  ),
          );
        },
      ),
      GoRoute(
        path: '/admin/payment-details',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final extra = state.extra is Map<String, dynamic>
              ? state.extra as Map<String, dynamic>
              : null;
          final bool isValid = extra != null &&
              extra['nameField'] is String &&
              extra['nameTenant'] is String &&
              extra['selectedDate'] is DateTime &&
              extra['hours'] is String &&
              extra['duration'] is int &&
              extra['totalPrice'] is int &&
              extra['downPaymentPrice'] is int &&
              extra['statusEarly'] is String &&
              extra['bookingId'] is int &&
              extra['paymentAmount'] is int;
          return ProtectedRoute(
            allowedRoles: _adminWorkerRoles,
            currentRole: authService.role,
            child: isValid
                ? PaymentDetailsAdminScreen(
                    nameField: extra['nameField'] as String,
                    nameTenant: extra['nameTenant'] as String,
                    selectedDate: extra['selectedDate'] as DateTime,
                    hours: extra['hours'] as String,
                    duration: extra['duration'] as int,
                    totalPrice: extra['totalPrice'] as int,
                    downPaymentPrice: extra['downPaymentPrice'] as int,
                    statusEarly: extra['statusEarly'] as String,
                    bookingId: extra['bookingId'] as int,
                    bookingDetailId: extra['bookingDetailId'] as int?,
                    paymentAmount: extra['paymentAmount'] as int,
                  )
                : const _MissingRouteDataScreen(
                    title: 'Detail Pembayaran Tidak Tersedia',
                    message:
                        'Data booking untuk pembayaran tidak ditemukan. Silakan pilih booking dari daftar.',
                    buttonLabel: 'Kembali ke Daftar Booking',
                    fallbackRoute: '/admin/list-booking',
                  ),
          );
        },
      ),
      GoRoute(
        path: '/admin/payment-status',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final extra = state.extra is Map<String, dynamic>
              ? state.extra as Map<String, dynamic>
              : null;
          final bool? isSuccess = extra?['isSuccess'] as bool?;
          final String? message = extra?['message'] as String?;
          return ProtectedRoute(
            allowedRoles: _adminWorkerRoles,
            currentRole: authService.role,
            child: SuccessfulPaymentAdminScreen(
              isSuccess: isSuccess,
              message: message ??
                  (isSuccess == true
                      ? 'Pembayaran berhasil dikonfirmasi.'
                      : 'Tidak ada data transaksi yang dapat diverifikasi. Silakan pilih transaksi dari daftar booking.'),
            ),
          );
        },
      ),
      GoRoute(
        path: '/admin/booking-detail/:booking_id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final String currentBookingId = state.pathParameters['booking_id']!;
          return ProtectedRoute(
            allowedRoles: _adminWorkerRoles,
            currentRole: authService.role,
            child: BookingDetailsAdminScreen(bookingId: currentBookingId),
          );
        },
      ),
      GoRoute(
        path: '/admin/change-booking/:booking_id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final String currentBookingId = state.pathParameters['booking_id']!;
          return ProtectedRoute(
            allowedRoles: _adminWorkerRoles,
            currentRole: authService.role,
            child: ChangeBookingAdminScreen(bookingId: currentBookingId),
          );
        },
      ),
    ],
  );
})();

class _MissingRouteDataScreen extends StatelessWidget {
  final String title;
  final String message;
  final String buttonLabel;
  final String fallbackRoute;

  const _MissingRouteDataScreen({
    required this.title,
    required this.message,
    required this.buttonLabel,
    required this.fallbackRoute,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        automaticallyImplyLeading: false,
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.info_outline_rounded,
                size: 64,
                color: Colors.blue,
              ),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  color: Colors.black54,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => context.go(fallbackRoute),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(buttonLabel),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
