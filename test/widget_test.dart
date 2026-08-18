import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:khdoum_hub_management/core/network/api_client.dart';
import 'package:khdoum_hub_management/core/network/hub_storage.dart';
import 'package:khdoum_hub_management/core/network/token_storage.dart';
import 'package:khdoum_hub_management/features/auth/providers/auth_provider.dart';
import 'package:khdoum_hub_management/features/auth/services/auth_service.dart';
import 'package:khdoum_hub_management/features/shelves/providers/shelves_provider.dart';
import 'package:khdoum_hub_management/features/shelves/services/shelf_service.dart';
import 'package:khdoum_hub_management/features/shipments/providers/hub_shipment_provider.dart';
import 'package:khdoum_hub_management/features/shipments/services/hub_shipment_service.dart';
import 'package:khdoum_hub_management/main.dart';

void main() {
  testWidgets('App loads login screen', (WidgetTester tester) async {
    final tokenStorage = TokenStorage();
    final hubStorage = HubStorage();
    final apiClient = ApiClient(tokenStorage);
    final authService = AuthService(apiClient);
    final hubShipmentService = HubShipmentService(apiClient);
    final shelfService = ShelfService(apiClient);

    late final HubShipmentProvider hubShipmentProvider;
    late final ShelvesProvider shelvesProvider;

    late final AuthProvider authProvider;
    authProvider = AuthProvider(
      authService: authService,
      tokenStorage: tokenStorage,
      hubStorage: hubStorage,
      onAuthenticated: () {
        hubShipmentProvider.prepareForSession();
        shelvesProvider.clear();
      },
    );

    hubShipmentProvider = HubShipmentProvider(hubShipmentService: hubShipmentService);
    shelvesProvider = ShelvesProvider(shelfService: shelfService);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
          ChangeNotifierProvider<HubShipmentProvider>.value(value: hubShipmentProvider),
          ChangeNotifierProvider<ShelvesProvider>.value(value: shelvesProvider),
        ],
        child: HubApp(
          authProvider: authProvider,
          hubShipmentProvider: hubShipmentProvider,
          shelvesProvider: shelvesProvider,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sign In'), findsOneWidget);
    expect(find.text('Phone'), findsOneWidget);
    expect(find.text('+923001234567'), findsOneWidget);
  });
}
