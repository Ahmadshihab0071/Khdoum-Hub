import 'package:flutter_test/flutter_test.dart';
import 'package:khdoum_hub_management/core/network/api_config.dart';

void main() {
  test('buildApiUri keeps /api prefix in final URL', () {
    expect(
      buildApiUri('/hub-user/sign-in').toString(),
      'https://f5vaidgazm.eu-west-2.awsapprunner.com/api/hub-user/sign-in',
    );
    expect(
      buildApiUri('/hub-user/shipment-statuses').toString(),
      'https://f5vaidgazm.eu-west-2.awsapprunner.com/api/hub-user/shipment-statuses',
    );
    expect(
      buildApiUri('/hub-user/hubs/abc/shipments').toString(),
      'https://f5vaidgazm.eu-west-2.awsapprunner.com/api/hub-user/hubs/abc/shipments',
    );
  });
}
