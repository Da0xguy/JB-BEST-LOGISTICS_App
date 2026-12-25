import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/account/account_pages.dart';
import '../features/account/account_screen.dart';
import '../features/account/profile_screen.dart';
import '../features/admin/admin_screen.dart';
import '../features/auth/auth_screens.dart';
import '../features/home/home_screen.dart';
import '../features/pickup/pickup_screen.dart';
import '../features/qr/qr_scanner_screen.dart';
import '../features/rider/rider_screen.dart';
import '../features/services/book_visit_screen.dart';
import '../features/services/services_screen.dart';
import '../features/staff/staff_screen.dart';
import '../features/tracking/shipment_screen.dart';
import '../features/tracking/track_screen.dart';
import '../models/user.dart';
import '../services/auth_service.dart';
import 'customer_shell.dart';

/// Browsing, tracking and booking are open to guests, as on the website.
const _needsCustomer = {
  '/shipments',
  '/appointments',
  '/mailbox',
  '/bills',
  '/profile',
  '/notifications',
};

String homeFor(User? user) => switch (user?.role) {
      UserRole.rider => '/rider',
      UserRole.staff => '/staff',
      UserRole.admin => '/admin',
      _ => '/home',
    };

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier(0);
  ref.listen(authProvider, (_, __) => refresh.value++);
  ref.onDispose(refresh.dispose);

  final router = GoRouter(
    initialLocation: '/home',
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authProvider);
      final user = auth.user;
      final path = state.uri.path;
      if (auth.isRestoring) return path == '/splash' ? null : '/splash';
      if (path == '/splash') return homeFor(user);

      if (user != null && user.mustChangePassword) {
        return path == '/change-password' ? null : '/change-password';
      }
      const authPages = {
        '/login',
        '/create-account',
        '/forgot-password',
        '/change-password',
      };
      if (user != null && authPages.contains(path)) {
        return homeFor(user);
      }
      if (user == null) {
        if (_needsCustomer.contains(path)) return '/login?next=$path';
        if (const {'/rider', '/staff', '/admin', '/change-password'}
            .contains(path)) {
          return '/login';
        }
        return null;
      }
      // Team members only see their own workspace, plus shared tools.
      if (user.role != UserRole.customer) {
        final shared = path.startsWith('/shipment/') || path == '/scan';
        return shared || path == homeFor(user) ? null : homeFor(user);
      }
      return const {'/rider', '/staff', '/admin'}.contains(path)
          ? '/home'
          : null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, __) => const SplashScreen()),
      StatefulShellRoute.indexedStack(
        builder: (_, __, shell) => CustomerShell(shell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: '/home', builder: (_, __) => const HomeScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/track', builder: (_, __) => const TrackScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
                path: '/services', builder: (_, __) => const ServicesScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
                path: '/account', builder: (_, __) => const AccountScreen()),
          ]),
        ],
      ),
      GoRoute(path: '/pickup', builder: (_, __) => const PickupScreen()),
      GoRoute(
        path: '/visit',
        builder: (_, state) =>
            BookVisitScreen(serviceId: state.uri.queryParameters['service']),
      ),
      GoRoute(
        path: '/shipment/:id',
        builder: (_, state) =>
            ShipmentScreen(trackingId: state.pathParameters['id']!),
      ),
      GoRoute(path: '/scan', builder: (_, __) => const QrScannerScreen()),
      GoRoute(
          path: '/shipments', builder: (_, __) => const MyShipmentsScreen()),
      GoRoute(
          path: '/appointments',
          builder: (_, __) => const AppointmentsScreen()),
      GoRoute(path: '/mailbox', builder: (_, __) => const MailboxScreen()),
      GoRoute(path: '/bills', builder: (_, __) => const BillsScreen()),
      GoRoute(path: '/profile', builder: (_, __) => const ProfileScreen()),
      GoRoute(
          path: '/notifications',
          builder: (_, __) => const NotificationsScreen()),
      GoRoute(
        path: '/login',
        builder: (_, state) =>
            LoginScreen(next: state.uri.queryParameters['next']),
      ),
      GoRoute(
        path: '/create-account',
        builder: (_, state) =>
            CreateAccountScreen(next: state.uri.queryParameters['next']),
      ),
      GoRoute(
          path: '/forgot-password',
          builder: (_, __) => const ForgotPasswordScreen()),
      GoRoute(
          path: '/change-password',
          builder: (_, __) => const ChangePasswordScreen()),
      GoRoute(path: '/rider', builder: (_, __) => const RiderScreen()),
      GoRoute(path: '/staff', builder: (_, __) => const StaffScreen()),
      GoRoute(path: '/admin', builder: (_, __) => const AdminScreen()),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
