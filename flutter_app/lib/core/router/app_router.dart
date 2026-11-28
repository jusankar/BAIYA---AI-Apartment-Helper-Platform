import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../data/repositories/auth_repository.dart';
import '../../features/auth/login_screen.dart';
import '../../features/baiya/baiya_grid_dashboard.dart';
import '../../features/baiya/work_order_detail_screen.dart';
import '../../features/house_owner/house_owner_dashboard.dart';
import '../../features/admin/admin_dashboard_screen.dart';
import '../../features/admin/dynamic_pricing_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final authUser = ref.watch(currentAppUserProvider);

  return GoRouter(
    initialLocation: '/login',
    redirect: (BuildContext context, GoRouterState state) {
      final user = authUser.valueOrNull;
      final isLoggingIn = state.matchedLocation == '/login';

      if (user == null) {
        return isLoggingIn ? null : '/login';
      }

      if (isLoggingIn) {
        switch (user.role) {
          case 'baiya':
            return '/baiya';
          case 'house_owner':
            return '/owner';
          case 'admin':
            return '/admin';
        }
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/baiya',
        builder: (context, state) => const BaiyaGridDashboard(),
        routes: [
          GoRoute(
            path: 'order/:orderId',
            builder: (context, state) => WorkOrderDetailScreen(
              orderId: state.pathParameters['orderId']!,
            ),
          ),
        ],
      ),
      GoRoute(
        path: '/owner',
        builder: (context, state) => const HouseOwnerDashboard(),
      ),
      GoRoute(
        path: '/admin',
        builder: (context, state) => const AdminDashboardScreen(),
        routes: [
          GoRoute(
            path: 'pricing',
            builder: (context, state) => const DynamicPricingScreen(),
          ),
        ],
      ),
    ],
  );
});
