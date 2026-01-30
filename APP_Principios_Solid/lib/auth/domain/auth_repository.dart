import '../data/auth_model.dart';

abstract class AuthRepository {
  // Ya existentes
  Future<AuthUser> login(String usuarioID, String password);
  Future<void> register(String usuarioID, String password, int idRol, String nombre, String carrera, String correo);

  // --- NUEVOS MÉTODOS PARA EL REGISTRO ---
  
  // Paso 0: Buscar en la API Escolar (Retorna Map con datos o null)
  Future<Map<String, dynamic>?> checkInstitutionalUser(String matricula);

  // Paso 0.5: Verificar si tiene permiso en tu Backend
  Future<Map<String, dynamic>> checkAccess(String id, int rol);

  // Paso 1: Enviar Código OTP
  Future<bool> sendOtp(String email);

  // Paso 2: Verificar Código OTP
  Future<bool> verifyOtp(String email, String code);
}