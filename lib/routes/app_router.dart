import 'package:go_router/go_router.dart';

import '../features/auth/providers/auth_provider.dart';
import '../features/auth/screens/login_screen.dart';
import '../features/shelves/models/shelf_model.dart';
import '../features/shelves/screens/add_shelf_screen.dart';
import '../features/shelves/screens/edit_shelf_screen.dart';
import '../features/shelves/screens/shelves_list_screen.dart';
import '../features/shipments/screens/assign_courier_screen.dart';
import '../features/shipments/screens/hub_shipment_detail_screen.dart';
import '../features/shipments/screens/hub_shipments_list_screen.dart';
import '../features/shipments/screens/update_status_screen.dart';

class AppRouter {
  AppRouter(this._authProvider);

  final AuthProvider _authProvider;

  static const String loginPath = '/login';
  static const String shipmentsPath = '/shipments';
  static const String shelvesPath = '/shelves';

  late final GoRouter router = GoRouter(
    initialLocation: _authProvider.isLoggedIn ? shipmentsPath : loginPath,
    refreshListenable: _authProvider,
    redirect: (context, state) {
      final isLoggedIn = _authProvider.isLoggedIn;
      final isLoggingIn = state.matchedLocation == loginPath;

      if (!isLoggedIn && !isLoggingIn) {
        return loginPath;
      }

      if (isLoggedIn && isLoggingIn) {
        // TODO: If selectedHubId is null after login (multi-hub user), redirect to a
        // hub-selection screen instead of /shipments — screen not yet built.
        return shipmentsPath;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: loginPath,
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: shelvesPath,
        name: 'shelves',
        builder: (context, state) => const ShelvesListScreen(),
        routes: [
          GoRoute(
            path: 'add',
            name: 'add-shelf',
            builder: (context, state) {
              final extra = state.extra;
              final existingShelves = extra is List<ShelfModel>
                  ? extra
                  : extra is List
                      ? extra.whereType<ShelfModel>().toList()
                      : const <ShelfModel>[];
              return AddShelfScreen(existingShelves: existingShelves);
            },
          ),
          GoRoute(
            path: 'edit',
            name: 'edit-shelf',
            builder: (context, state) {
              final extra = state.extra;
              if (extra is ShelfEditArgs) {
                return EditShelfScreen(
                  shelf: extra.shelf,
                  existingShelves: extra.existingShelves,
                );
              }
              return const ShelvesListScreen();
            },
          ),
        ],
      ),
      GoRoute(
        path: shipmentsPath,
        name: 'shipments',
        builder: (context, state) => const HubShipmentsListScreen(),
        routes: [
          GoRoute(
            path: ':trackingId',
            name: 'shipment-detail',
            builder: (context, state) {
              final trackingId = state.pathParameters['trackingId']!;
              return HubShipmentDetailScreen(trackingId: trackingId);
            },
            routes: [
              GoRoute(
                path: 'assign-courier',
                name: 'assign-courier',
                builder: (context, state) {
                  final trackingId = state.pathParameters['trackingId']!;
                  return AssignCourierScreen(trackingId: trackingId);
                },
              ),
              GoRoute(
                path: 'update-status',
                name: 'update-status',
                builder: (context, state) {
                  final trackingId = state.pathParameters['trackingId']!;
                  return UpdateStatusScreen(trackingId: trackingId);
                },
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
