import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../data/repositories/auth_repository.dart';
import '../../features/auth/login_screen.dart';
import '../../features/baiya/baiya_grid_dashboard.dart';
import '../../features/baiya/door_tasks_list_screen.dart';
import '../../features/baiya/work_order_detail_screen.dart';
import '../../features/house_owner/house_owner_dashboard.dart';
import '../../features/admin/admin_dashboard_screen.dart';
import '../../features/admin/dynamic_pricing_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final savedUser = ref.read(loggedInUserProvider);
  String startRoute = '/login';
  if (savedUser != null) {
    if (savedUser.role == 'admin') {
      startRoute = '/admin';
    } else if (savedUser.role == 'baiya') {
      startRoute = '/baiya';
    } else {
      startRoute = '/owner';
    }
  }

  return GoRouter(
    initialLocation: startRoute,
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
            path: 'door/:doorNumber',
            builder: (context, state) => DoorTasksListScreen(
              doorNumber: state.pathParameters['doorNumber']!,
            ),
          ),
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
