import 'dart:convert';
import 'package:http/http.dart' as http;

/// Configuración de URLs de la API
class ApiConfig {
  static const String kApiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://192.168.1.5:5000',
  );

  static String get kApiUrl => '$kApiBaseUrl/reportes/';
  static String get kLoginUrl => '$kApiBaseUrl/login';
  static String get kRegisterUrl => '$kApiBaseUrl/usuarios/crear';
  static String get kUsuarioEstadoUrl => '$kApiBaseUrl/usuario-estado';
  static String get kEnviarCodigoUrl => '$kApiBaseUrl/enviar-codigo';
  static String get kVerificarCodigoUrl => '$kApiBaseUrl/verificar-codigo';
  static String get kRecuperarEnviarCodigoUrl => '$kApiBaseUrl/recuperar-usuario/enviar-codigo';
  static String get kRecuperarVerificarUrl => '$kApiBaseUrl/recuperar-usuario/verificar';
}

/// Servicio API para manejar todas las peticiones HTTP
class ApiService {
  final http.Client _client;

  ApiService({http.Client? client}) : _client = client ?? http.Client();

  /// Realiza login de usuario
  Future<ApiResponse> login(String usuario, String clave) async {
    try {
      final response = await _client
          .post(
            Uri.parse(ApiConfig.kLoginUrl),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'usuario': usuario,
              'clave': clave,
            }),
          )
          .timeout(const Duration(seconds: 10));

      final data = jsonDecode(response.body);
      return ApiResponse(
        success: response.statusCode == 200 && data['success'] == true,
        statusCode: response.statusCode,
        data: data,
        message: data['message'] ?? data['detail'] ?? '',
      );
    } catch (e) {
      return ApiResponse(
        success: false,
        statusCode: 0,
        data: null,
        message: e.toString(),
      );
    }
  }

  /// Registra un nuevo usuario
  Future<ApiResponse> register({
    required String usuario,
    required String clave,
    required String nombres,
    required String telefono,
    required String correo,
  }) async {
    try {
      final response = await _client
          .post(
            Uri.parse(ApiConfig.kRegisterUrl),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'usuario': usuario,
              'clave': clave,
              'nombres': nombres,
              'telefono': telefono,
              'correo': correo,
            }),
          )
          .timeout(const Duration(seconds: 12));

      final data = jsonDecode(response.body);
      return ApiResponse(
        success: response.statusCode == 200,
        statusCode: response.statusCode,
        data: data,
        message: data['detail']?.toString() ?? '',
      );
    } catch (e) {
      return ApiResponse(
        success: false,
        statusCode: 0,
        data: null,
        message: e.toString(),
      );
    }
  }

  /// Obtiene estado del usuario
  Future<ApiResponse> getUserStatus(String email) async {
    try {
      final response = await _client
          .get(
            Uri.parse('${ApiConfig.kUsuarioEstadoUrl}/$email'),
            headers: {'Content-Type': 'application/json'},
          )
          .timeout(const Duration(seconds: 8));

      final data = jsonDecode(response.body);
      return ApiResponse(
        success: response.statusCode == 200,
        statusCode: response.statusCode,
        data: data,
        message: '',
      );
    } catch (e) {
      return ApiResponse(
        success: false,
        statusCode: 0,
        data: null,
        message: e.toString(),
      );
    }
  }

  /// Envía código de verificación
  Future<ApiResponse> enviarCodigo(String email) async {
    try {
      final response = await _client
          .post(
            Uri.parse(ApiConfig.kEnviarCodigoUrl),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'email': email}),
          )
          .timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body);
      return ApiResponse(
        success: response.statusCode == 200,
        statusCode: response.statusCode,
        data: data,
        message: data['detail']?.toString() ?? '',
      );
    } catch (e) {
      return ApiResponse(
        success: false,
        statusCode: 0,
        data: null,
        message: e.toString(),
      );
    }
  }

  /// Verifica código de verificación
  Future<ApiResponse> verificarCodigo(String codigo) async {
    try {
      final response = await _client
          .post(
            Uri.parse(ApiConfig.kVerificarCodigoUrl),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'codigo': codigo}),
          )
          .timeout(const Duration(seconds: 10));

      final data = jsonDecode(response.body);
      return ApiResponse(
        success: response.statusCode == 200,
        statusCode: response.statusCode,
        data: data,
        message: data['detail']?.toString() ?? '',
      );
    } catch (e) {
      return ApiResponse(
        success: false,
        statusCode: 0,
        data: null,
        message: e.toString(),
      );
    }
  }

  /// Envía reporte al servidor
  Future<ApiResponse> enviarReporte(Map<String, dynamic> data) async {
    try {
      final response = await _client
          .post(
            Uri.parse(ApiConfig.kApiUrl),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(data),
          )
          .timeout(const Duration(seconds: 30));

      final responseData = jsonDecode(response.body);
      return ApiResponse(
        success: response.statusCode == 200,
        statusCode: response.statusCode,
        data: responseData,
        message: responseData['detail']?.toString() ?? '',
      );
    } catch (e) {
      return ApiResponse(
        success: false,
        statusCode: 0,
        data: null,
        message: e.toString(),
      );
    }
  }

  /// Recupera usuario (envía código)
  Future<ApiResponse> recuperarEnviarCodigo(String email) async {
    try {
      final response = await _client
          .post(
            Uri.parse(ApiConfig.kRecuperarEnviarCodigoUrl),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'email': email}),
          )
          .timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body);
      return ApiResponse(
        success: response.statusCode == 200 && data['success'] == true,
        statusCode: response.statusCode,
        data: data,
        message: data['message'] ?? data['detail']?.toString() ?? '',
      );
    } catch (e) {
      return ApiResponse(
        success: false,
        statusCode: 0,
        data: null,
        message: e.toString(),
      );
    }
  }

  /// Recupera usuario (verifica código)
  Future<ApiResponse> recuperarVerificar({
    required String email,
    required String codigo,
    required String nuevaClave,
  }) async {
    try {
      final response = await _client
          .post(
            Uri.parse(ApiConfig.kRecuperarVerificarUrl),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'email': email,
              'codigo': codigo,
              'nueva_clave': nuevaClave,
            }),
          )
          .timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body);
      return ApiResponse(
        success: response.statusCode == 200 && data['success'] == true,
        statusCode: response.statusCode,
        data: data,
        message: data['message'] ?? data['detail']?.toString() ?? '',
      );
    } catch (e) {
      return ApiResponse(
        success: false,
        statusCode: 0,
        data: null,
        message: e.toString(),
      );
    }
  }

  void dispose() {
    _client.close();
  }
}

/// Respuesta estándar de la API
class ApiResponse {
  final bool success;
  final int statusCode;
  final dynamic data;
  final String message;

  ApiResponse({
    required this.success,
    required this.statusCode,
    required this.data,
    required this.message,
  });
}
