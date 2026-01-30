import 'package:flutter/material.dart';
import '../domain/auth_repository.dart';
import '../data/auth_model.dart';

class AuthProvider extends ChangeNotifier {
  final AuthRepository repository;

  AuthProvider(this.repository);

  // --- ESTADO GLOBAL ---
  AuthUser? _currentUser;
  bool _isLoading = false;
  String? _errorMessage;

  // --- ESTADO DEL REGISTRO (NUEVO) ---
  int _currentStep = 0;
  Map<String, dynamic>? _foundUser; // Guardamos los datos del usuario encontrado

  // --- GETTERS ---
  AuthUser? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  
  // Getters para el Registro
  int get currentStep => _currentStep;
  Map<String, dynamic>? get foundUser => _foundUser;

  // ==========================================================
  // LÓGICA DE REGISTRO PASO A PASO (MovidA desde la UI)
  // ==========================================================

  // Reiniciar el proceso (útil al salir de la pantalla)
  void resetRegister() {
    _currentStep = 0;
    _foundUser = null;
    _errorMessage = null;
    _isLoading = false;
    notifyListeners();
  }

  void prevStep() {
    if (_currentStep > 0) {
      _currentStep--;
      notifyListeners();
    }
  }

  // PASO 0: Buscar Usuario y Validar Acceso
  Future<bool> searchUser(String matricula) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // 1. Obtenemos el JSON crudo del Backend
      final rawResponse = await repository.checkInstitutionalUser(matricula);
      
      if (rawResponse == null) {
        throw Exception("Usuario no encontrado en la API escolar.");
      }

      // 🔍 AQUÍ ESTÁ LA MAGIA: Desempaquetamos los datos
      Map<String, dynamic> datosLimpios;

      // Verificamos si viene anidado como: { "Data": { "student": [...] } }
      if (rawResponse.containsKey('Data') && 
          rawResponse['Data']['student'] != null && 
          (rawResponse['Data']['student'] as List).isNotEmpty) {
        
        // Sacamos al primer estudiante de la lista
        datosLimpios = rawResponse['Data']['student'][0];
      
      } else if (rawResponse.containsKey('Data') && 
                 rawResponse['Data']['employee'] != null && 
                 (rawResponse['Data']['employee'] as List).isNotEmpty) {
         // Por si es empleado (para futuros casos)
         datosLimpios = rawResponse['Data']['employee'][0];
      } else {
        // Si ya venía limpio o es otro formato
        datosLimpios = rawResponse;
      }

      // 2. Deducir Rol e ID
      int rol = 3; // Por defecto Estudiante
      String idValidar = datosLimpios['MATRICULA']?.toString() ?? matricula;

      // Si tiene clave de empleado o el type era EMPLEADO
      if (rawResponse['type'] == 'EMPLEADO' || datosLimpios.containsKey('NUMEMPLEADO')) {
        rol = 1; // Preceptor/Empleado
        idValidar = datosLimpios['NUMEMPLEADO']?.toString() ?? idValidar;
      }

      // 3. Validar Acceso con tu Backend (Usando el ID limpio)
      final accessResponse = await repository.checkAccess(idValidar, rol);

      if (accessResponse['success'] == true) {
        _foundUser = datosLimpios; // ✅ Guardamos los datos YA LIMPIOS
        _currentStep = 1;     
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        throw Exception(accessResponse['message'] ?? "Acceso denegado.");
      }

    } catch (e) {
      _errorMessage = e.toString().replaceAll("Exception: ", "");
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // PASO 1: Enviar Código OTP
  Future<bool> sendOtp(String email) async {
    _isLoading = true;
    notifyListeners();

    try {
      final exito = await repository.sendOtp(email);
      if (exito) {
        _currentStep = 2; // Avanzamos a poner el código
      } else {
        _errorMessage = "No se pudo enviar el correo.";
      }
      _isLoading = false;
      notifyListeners();
      return exito;
    } catch (e) {
      _errorMessage = "Error de conexión al enviar correo.";
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // PASO 2: Verificar Código OTP
  Future<bool> verifyOtp(String email, String code) async {
    _isLoading = true;
    notifyListeners();

    try {
      final esValido = await repository.verifyOtp(email, code);
      if (esValido) {
        _currentStep = 3; // Avanzamos a poner contraseña
      } else {
        _errorMessage = "Código incorrecto o expirado.";
      }
      _isLoading = false;
      notifyListeners();
      return esValido;
    } catch (e) {
      _errorMessage = "Error al verificar código.";
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // ==========================================================
  // MÉTODOS EXISTENTES (LOGIN Y REGISTRO FINAL)
  // ==========================================================

  Future<bool> login(String usuarioID, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _currentUser = await repository.login(usuarioID, password);
      _isLoading = false;
      notifyListeners();
      return true; 
    } catch (e) {
      _errorMessage = e.toString().replaceAll("Exception: ", "");
      _isLoading = false;
      notifyListeners();
      return false; 
    }
  }

  Future<bool> register({
    required String usuarioID, 
    required String password, 
    required int idRol,
    required String nombre, 
    required String carrera, 
    required String correo
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      await repository.register(usuarioID, password, idRol, nombre, carrera, correo);
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll("Exception: ", "");
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  void logout() {
    _currentUser = null;
    resetRegister(); // Limpiamos el registro también al salir
    notifyListeners();
  }
}