import 'package:flutter/foundation.dart';

/// Whether the native [google_maps_flutter] widget should be used.
///
/// Only true on Android and iOS. Web and desktop targets use the embedded
/// OpenStreetMap (Leaflet) map instead — the plugin reports macOS on Mac browsers
/// and has no implementation for macOS/Windows/Linux desktop.
bool get useNativeGoogleMap {
  if (kIsWeb) {
    return false;
  }

  switch (defaultTargetPlatform) {
    case TargetPlatform.android:
    case TargetPlatform.iOS:
      return true;
    case TargetPlatform.macOS:
    case TargetPlatform.windows:
    case TargetPlatform.linux:
    case TargetPlatform.fuchsia:
      return false;
  }
}
