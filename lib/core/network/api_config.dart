const bool useStaging = false;

const String _khdoumHost = useStaging ? 'https://staging.khdoum.com' : 'https://api.khdoum.com';

/// API root used by all services.
/// Include `/api` here; service paths should be `/hub-user/...` (no `/api` prefix).
const String apiBaseUrl = '$_khdoumHost/api';

/// Builds an absolute API [Uri] for [path] (e.g. `/hub-user/sign-in`).
Uri buildApiUri(String path) {
  final normalizedPath = path.startsWith('/') ? path : '/$path';
  final baseUri = Uri.parse(apiBaseUrl);
  final mergedPath = '${baseUri.path}$normalizedPath'.replaceAll('//', '/');

  return Uri(scheme: baseUri.scheme, host: baseUri.host, port: baseUri.hasPort ? baseUri.port : null, path: mergedPath);
}

/// Encodes a value used in a URL path segment.
String encodePathSegment(String value) => Uri.encodeComponent(value);
