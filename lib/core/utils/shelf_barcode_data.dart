/// Data for a shelf barcode that also carries the shelf's Hub ID, so the
/// courier app can match it against the shipment's hub.
///
/// A UUID Hub ID is written as 40 digits (`<shelfId>-H<digits>`) so the
/// Code 128 barcode stays short enough to scan. Any other Hub ID is written
/// as text (`<shelfId>-HUB-<hubId>`).
String shelfBarcodeData(String shelfId, String hubId) {
  final id = shelfId.trim();
  final hub = hubId.trim();
  if (id.isEmpty || hub.isEmpty) return id;
  final hex = hub.replaceAll('-', '');
  if (RegExp(r'^[0-9a-fA-F]{32}$').hasMatch(hex)) {
    final digits = BigInt.parse(hex, radix: 16).toString().padLeft(40, '0');
    return '$id-H$digits';
  }
  return '$id-HUB-$hub';
}
