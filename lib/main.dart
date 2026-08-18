import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/network/api_client.dart';
import 'core/network/hub_storage.dart';
import 'core/network/token_storage.dart';
import 'core/theme/colors.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/auth/services/auth_service.dart';
import 'features/shelves/providers/shelves_provider.dart';
import 'features/shelves/services/shelf_service.dart';
import 'features/shipments/providers/hub_shipment_provider.dart';
import 'features/shipments/services/hub_shipment_service.dart';
import 'routes/app_router.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final tokenStorage = TokenStorage();
  final hubStorage = HubStorage();
  final apiClient = ApiClient(tokenStorage);
  final authService = AuthService(apiClient);
  final hubShipmentService = HubShipmentService(apiClient);
  final shelfService = ShelfService(apiClient);

  final hubShipmentProvider = HubShipmentProvider(
    hubShipmentService: hubShipmentService,
  );
  final shelvesProvider = ShelvesProvider(shelfService: shelfService);

  late final AuthProvider authProvider;
  authProvider = AuthProvider(
    authService: authService,
    tokenStorage: tokenStorage,
    hubStorage: hubStorage,
    onAuthenticated: () {
      hubShipmentProvider.prepareForSession(showLoading: true);
      shelvesProvider.clear();
    },
    onLoggedOut: () {
      hubShipmentProvider.clear();
      shelvesProvider.clear();
    },
  );

  await authProvider.tryAutoLogin();

  runApp(
    HubApp(
      authProvider: authProvider,
      hubShipmentProvider: hubShipmentProvider,
      shelvesProvider: shelvesProvider,
    ),
  );
}

class HubApp extends StatefulWidget {
  const HubApp({
    super.key,
    required this.authProvider,
    required this.hubShipmentProvider,
    required this.shelvesProvider,
  });

  final AuthProvider authProvider;
  final HubShipmentProvider hubShipmentProvider;
  final ShelvesProvider shelvesProvider;

  @override
  State<HubApp> createState() => _HubAppState();
}

class _HubAppState extends State<HubApp> {
  late final AppRouter _appRouter;

  @override
  void initState() {
    super.initState();
    _appRouter = AppRouter(widget.authProvider);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.authProvider.isLoggedIn) {
        widget.hubShipmentProvider.prepareForSession(showLoading: true);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: widget.authProvider),
        ChangeNotifierProvider<HubShipmentProvider>.value(
          value: widget.hubShipmentProvider,
        ),
        ChangeNotifierProvider<ShelvesProvider>.value(
          value: widget.shelvesProvider,
        ),
      ],
      child: MaterialApp.router(
        title: 'Khdoum Hub Management',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: kRed),
          scaffoldBackgroundColor: kBackground,
          useMaterial3: true,
        ),
        routerConfig: _appRouter.router,
      ),
    );
  }
}
