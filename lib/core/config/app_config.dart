class AppConfig {
  const AppConfig._();

  static const String defaultApiBaseUrl = 'https://ybos.yaandu.com';

  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: defaultApiBaseUrl,
  );

  static String? _runtimeOverrideBaseUrl;

  static void setOverrideBaseUrl(String? url) {
    final trimmed = (url ?? '').trim();
    if (trimmed.isEmpty) {
      _runtimeOverrideBaseUrl = null;
      return;
    }
    _runtimeOverrideBaseUrl =
        trimmed.endsWith('/') ? trimmed.substring(0, trimmed.length - 1) : trimmed;
  }

  static String get normalizedBaseUrl {
    final active = _runtimeOverrideBaseUrl ?? apiBaseUrl;
    final trimmed = active.trim();
    if (trimmed.endsWith('/')) {
      return trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  static Uri buildUri(String path, [Map<String, dynamic>? queryParameters]) {
    final cleanPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$normalizedBaseUrl$cleanPath');
    if (queryParameters == null || queryParameters.isEmpty) {
      return uri;
    }
    final filtered = <String, String>{};
    queryParameters.forEach((key, value) {
      if (value != null && value.toString().isNotEmpty) {
        filtered[key] = value.toString();
      }
    });
    return uri.replace(
      queryParameters: filtered.isEmpty ? null : filtered,
    );
  }
}
