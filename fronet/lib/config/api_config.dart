import 'environment.dart';

class ApiConfig {
  static const String _devBaseUrl =
      'http://127.0.0.1:8000';
  static const String _stagingBaseUrl =
      'https://gurubackend.usbtopia.usbbog.edu.co';
  static const String _prodBaseUrl =
      'https://gurubackend.usbtopia.usbbog.edu.co';

  static String get baseUrl {
    switch (EnvironmentConfig.environment) {
      case Environment.development:
        return _devBaseUrl;
      case Environment.staging:
        return _stagingBaseUrl;
      case Environment.production:
        return _prodBaseUrl;
    }
  }

  // Endpoints
  static String get loginEndpoint => '$baseUrl/auth/login.php';
  static String get productosEndpoint => '$baseUrl/products/list.php'; // <-- agregar

  static const Duration requestTimeout = Duration(seconds: 10);

  static const Map<String, String> defaultHeaders = {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  static bool isLocalNetwork() {
    return baseUrl.contains('172.16.1.82');
  }

  static String get debugInfo {
    return '''
    Entorno: ${EnvironmentConfig.environmentName}
    URL Base: $baseUrl
    Endpoint Login: $loginEndpoint
    Endpoint Productos: $productosEndpoint
    Timeout: ${requestTimeout.inSeconds}s
    Red Local: ${isLocalNetwork()}
    ''';
  }
}
