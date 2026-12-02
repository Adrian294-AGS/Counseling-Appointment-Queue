class AppConfig {
  // API_BASE_URL is injected via --dart-define=API_BASE_URL during build.
  // NEVER hardcode production secrets, API keys, or database credentials in source control.
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:3000',
  );
}
