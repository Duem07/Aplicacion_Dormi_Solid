import 'dart:convert';
import 'package:http/http.dart' as http; // Necesario para la API de OTP
import '../../core/api/api_client.dart';
import '../../config/api_config.dart'; // Asegúrate de tener este import
import '../domain/auth_repository.dart';
import 'auth_model.dart';

class AuthRepositoryImpl implements AuthRepository {
  final ApiClient apiClient;

  AuthRepositoryImpl(this.apiClient);

  // --- VARIABLES PARA OTP (Traídas de tu código viejo) ---
  static const String _otpApiBase = ApiConfig.otpApiUrl;
  final String _otpServiceUser = "irving.patricio@ulv.edu.mx";
  final String _otpServicePass = "irya0904";

  // ===============================================================
  // 1. LOGIN Y REGISTRO (Usan tu Backend Node.js)
  // ===============================================================

  @override
  Future<AuthUser> login(String usuarioID, String password) async {
    final response = await apiClient.post('/auth/login', {
      'usuarioID': usuarioID,
      'password': password,
    });

    if (response['success'] == true) {
      return AuthUser.fromJson(response['data']);
    } else {
      throw Exception(response['message'] ?? 'Error al iniciar sesión');
    }
  }

  @override
  Future<void> register(String usuarioID, String password, int idRol, String nombre, String carrera, String correo) async {
    await apiClient.post('/auth/register', {
      'usuarioID': usuarioID,
      'password': password,
      'idRol': idRol,
      'nombreCompleto': nombre,
      'carrera': carrera,
      'correo': correo
    });
  }

  // ===============================================================
  // 2. BUSQUEDA DE USUARIO (Usa tu Backend Node.js)
  // ===============================================================

  @override
  Future<Map<String, dynamic>?> checkInstitutionalUser(String matricula) async {
    try {
      // Llama a tu backend, que a su vez llama a la API del profe
      final response = await apiClient.get('/auth/check-student/$matricula');
      return response['data'];
    } catch (e) {
      return null;
    }
  }

  @override
  Future<Map<String, dynamic>> checkAccess(String id, int rol) async {
    try {
      final response = await apiClient.post('/auth/check-access', {
        'id': id,
        'rol': rol
      });
      return response;
    } catch (e) {
      return {'success': false, 'message': 'Error de conexión'};
    }
  }

  // ===============================================================
  // 3. LÓGICA OTP (Copiada y adaptada de tu AuthService viejo)
  // ===============================================================

  // Método Privado: Obtener Token OTP
  Future<String?> _getOtpServiceToken() async {
    final url = Uri.parse('$_otpApiBase/user/login');
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          "email": _otpServiceUser,
          "password": _otpServicePass
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['token'];
      }
      return null;
    } catch (e) {
      print("Error obteniendo token OTP: $e");
      return null;
    }
  }

  @override
  Future<bool> sendOtp(String email) async {
    print("Obteniendo token OTP...");
    final token = await _getOtpServiceToken();

    if (token == null) {
      print("ERROR: No se pudo obtener el token.");
      return false;
    }

    final url = Uri.parse('$_otpApiBase/otp_app/');

    try {
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'x-access-token': token // Tu cabecera especial
        },
        body: jsonEncode({
          "email": email,
          "subject": "Código de Verificación - Hogar Varones",
          "message": "Tu código de verificación es:",
          "duration": 5 // Les damos 5 minutos
        }),
      );

      print("Respuesta Enviar OTP: ${response.statusCode}");

      if (response.statusCode == 200 || response.statusCode == 201) {
        return true;
      } else {
        print("Error del servidor OTP: ${response.body}");
        return false;
      }
    } catch (e) {
      print("Excepción enviando OTP: $e");
      return false;
    }
  }

  @override
  Future<bool> verifyOtp(String email, String code) async {
    final token = await _getOtpServiceToken();
    if (token == null) return false;

    final url = Uri.parse('$_otpApiBase/email_verification/verifyOTP');

    try {
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'x-access-token': token
        },
        body: jsonEncode({
          "email": email,
          "otp": code
        }),
      );

      print("Respuesta Verificar OTP: ${response.statusCode} - ${response.body}");

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['verified'] == true;
      }
      return false;
    } catch (e) {
      print("Error verificando OTP: $e");
      return false;
    }
  }
}