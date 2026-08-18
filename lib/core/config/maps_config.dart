/// Google Maps API keys for native mobile maps (Android / iOS).
///
/// Web and desktop use OpenStreetMap via Leaflet and do not need a browser key.
/// Pass a web key only if you later re-enable Google Maps on web:
/// `flutter run -d chrome --dart-define=GOOGLE_MAPS_WEB_API_KEY=your_browser_key`
class MapsConfig {
  MapsConfig._();

  static const String androidApiKey = 'AIzaSyCCtfLMbx3uM5nMRrMrbvbc1atnyCfgxNw';
  static const String iosApiKey = 'AIzaSyBmlEbCLMikFSu0tWpNukhC4hTuy28RfZQ';

  /// Reserved for optional future Google Maps web usage.
  static const String webApiKey = String.fromEnvironment(
    'GOOGLE_MAPS_WEB_API_KEY',
    defaultValue: 'AIzaSyBAw6EGik8PcgVy-5QZM3UAlJDWHWdBqOE',
  );

  static const double defaultLatitude = 31.9539;
  static const double defaultLongitude = 35.9106;

  static bool get hasWebApiKey => webApiKey.isNotEmpty;
}
