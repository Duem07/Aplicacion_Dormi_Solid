import 'dart:convert';
import 'package:http/http.dart' as http;
// Importa tu archivo de configuración. Ajusta la ruta si es necesario.
import '../../config/api_config.dart'; 

class ApiClient {


  // Método GET Genérico
  Future<dynamic> get(String path) async {
    // Usamos ApiConfig.baseUrl
    final url = Uri.parse('${ApiConfig.baseUrl}$path'); 
    
    try {
      final response = await http.get(url);
      return _processResponse(response);
    } catch (e) {
      throw Exception('Error de conexión GET: $e');
    }
  }

  // Método POST Genérico
  Future<dynamic> post(String path, Map<String, dynamic> body) async {
    // Usamos ApiConfig.baseUrl
    final url = Uri.parse('${ApiConfig.baseUrl}$path');

    print("POST Request to: $url"); // Log útil para depurar

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );

      return _processResponse(response);
    } catch (e) {
      throw Exception('Error de conexión POST: $e');
    }
  }

  // Método privado para procesar respuestas y errores comunes
  dynamic _processResponse(http.Response response) {
    print("Status Code: ${response.statusCode}");
    print("Response Body: ${response.body}");

    final decodedBody = jsonDecode(response.body);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decodedBody;
    } else {
      // Si el backend devuelve un mensaje de error, lo lanzamos como excepción
      throw Exception(decodedBody['message'] ?? 'Error desconocido en la petición');
    }
  }
}