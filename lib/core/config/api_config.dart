class ApiConfig {
  static const String baseUrl = "http://10.79.28.69:8000";
  static const String mantenimientosUrl = String.fromEnvironment(
    'MANTENIMIENTOS_API_URL',
    defaultValue: '$baseUrl/api',
  );
}
