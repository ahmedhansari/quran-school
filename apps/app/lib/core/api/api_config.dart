/// Configuration for the backend API client (`apps/server`, `/api/v1`).
///
/// No secrets are hardcoded here; tokens live in [TokenStore].
class ApiConfig {
  const ApiConfig({
    required this.baseUrl,
    required this.appVersion,
    required this.deviceIdProvider,
    this.schoolIdProvider,
    this.connectTimeout = const Duration(seconds: 15),
    this.receiveTimeout = const Duration(seconds: 30),
    this.sendTimeout = const Duration(seconds: 30),
  });

  final String baseUrl;
  final String appVersion;
  final Future<String> Function() deviceIdProvider;
  final Future<String?> Function()? schoolIdProvider;
  final Duration connectTimeout;
  final Duration receiveTimeout;
  final Duration sendTimeout;
}
