/// Paths of the bundled brand assets used across the hub UI.
///
/// Map markers are intentionally NOT listed here — they live in
/// `MapMarkerAssets` (features/shipments/utils/map_marker_assets.dart) and
/// must keep pointing at the provided pickup / drop-off marker images.
class AppAssets {
  AppAssets._();

  // Logos
  static const String logoOnNavy = 'assets/icons/khdoum white.svg';
  static const String logoOnCream = 'assets/icons/logo copy.svg';
  static const String logoOrange = 'assets/icons/khdoum orabg.svg';
  static const String kWatermark = 'assets/icons/g5.svg';

  // Navigation / entity icons (single-colour, tinted at runtime)
  static const String shipments = 'assets/icons/Shipments.svg';
  static const String couriers = 'assets/icons/Couriers.svg';
  static const String recipients = 'assets/icons/Recipients.svg';
  static const String senders = 'assets/icons/Senders.svg';
  static const String routes = 'assets/icons/Simplification.svg';
  static const String calendarClock = 'assets/icons/notification1.svg';
  static const String profile = 'assets/icons/profile.svg';

  // Actions
  static const String save = 'assets/icons/save.svg';
  static const String delete = 'assets/icons/delete.svg';
  static const String export = 'assets/icons/export.svg';
  static const String pending = 'assets/icons/pending.svg';
  static const String addAdmin = 'assets/icons/add_admin.svg';

  // Tracker
  static const String timelineCompleted = 'assets/icons/Timeline icon.svg';
  static const String timelinePending = 'assets/icons/timeline_pending.svg';

  // Raster
  static const String governorates = 'assets/icons/governorates.png';
  static const String hubs = 'assets/icons/hubs.png';
  static const String serviceArea = 'assets/icons/services_area.png';
  static const String logout = 'assets/images/logout.png';
  static const String addCircle = 'assets/images/add 1.png';
  static const String checkCircle = 'assets/images/check.png';
}
