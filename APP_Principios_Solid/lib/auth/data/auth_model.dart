class AuthUser {
  final String usuarioID;
  final int idRol;
  final String? nombreCompleto;
  final String? correo;
  final String? carrera;
  final int? idCuarto; // Puede ser null o 0

  AuthUser({
    required this.usuarioID,
    required this.idRol,
    this.nombreCompleto,
    this.correo,
    this.carrera,
    this.idCuarto,
  });

  // Convertir JSON del Backend a Objeto Dart
  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      usuarioID: json['UsuarioID'],
      idRol: json['IdRol'],
      nombreCompleto: json['NombreCompleto'],
      correo: json['Correo'],
      carrera: json['Carrera'],
      idCuarto: json['IdCuarto'],
    );
  }

  // Para enviar al backend (si fuera necesario)
  Map<String, dynamic> toJson() {
    return {
      'usuarioID': usuarioID,
      'password': '', // Nunca guardamos password aquí por seguridad
    };
  }
}