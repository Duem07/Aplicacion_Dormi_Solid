import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../presentation/auth_provider.dart'; // Asegúrate que la ruta sea correcta

class RegistroScreen extends StatefulWidget {
  const RegistroScreen({super.key});

  @override
  State<RegistroScreen> createState() => _RegistroScreenState();
}

class _RegistroScreenState extends State<RegistroScreen> {
  // ❌ Eliminamos _authService y variables de estado locales
  final _formKey = GlobalKey<FormState>();

  // Controladores (Se mantienen igual)
  final matriculaCtrl = TextEditingController();
  final emailVerifyCtrl = TextEditingController();
  final codeCtrl = TextEditingController();
  final passCtrl = TextEditingController();
  final confirmPassCtrl = TextEditingController();

  // Estado UI local (Solo visual)
  bool _obscurePass = true;
  bool _obscureConfirm = true;

  @override
  void dispose() {
    // Buena práctica: limpiar controladores
    matriculaCtrl.dispose();
    emailVerifyCtrl.dispose();
    codeCtrl.dispose();
    passCtrl.dispose();
    confirmPassCtrl.dispose();
    super.dispose();
  }

  // --- LÓGICA REFACTORIZADA CON PROVIDER ---

  // Paso 0: Buscar Usuario
  void _searchUser() async {
    if (matriculaCtrl.text.trim().isEmpty) {
      _showSnack('Ingresa una matrícula', Colors.orange);
      return;
    }

    FocusScope.of(context).unfocus();
    
    // Llamamos al Provider
    final provider = Provider.of<AuthProvider>(context, listen: false);
    final exito = await provider.searchUser(matriculaCtrl.text.trim());

    if (!exito) {
      _showSnack(provider.errorMessage ?? 'Error al buscar usuario', Colors.red);
    }
  }

  // Paso 1: Verificar Correo y Enviar OTP
 // Paso 1: Verificar Correo y Enviar OTP
  void _verifyEmail() async {
    final provider = Provider.of<AuthProvider>(context, listen: false);
    final userMap = provider.foundUser;

    if (userMap == null) return;

    // 1. Obtenemos el correo REAL de la base de datos
    // Usamos las mismas llaves que ya confirmamos que funcionan
    final correoOficialRaw = userMap['CORREO_INSTITUCIONAL'] ?? userMap['CORREO_PERSONAL'] ?? '';
    
    // 2. LIMPIEZA: Lo convertimos a String, quitamos espacios y pasamos a minúsculas
    final correoOficial = correoOficialRaw.toString().trim().toLowerCase();
    
    // 3. LIMPIEZA: Hacemos lo mismo con lo que escribió el usuario
    final correoInput = emailVerifyCtrl.text.trim().toLowerCase();

    // 🔍 DEBUG: Mira la consola para ver por qué fallaba antes
    print("COMPARANDO CORREOS:");
    print("Oficial (BD): '$correoOficial'");
    print("Usuario (Tú): '$correoInput'");

    // 4. COMPARACIÓN ROBUSTA
    if (correoInput != correoOficial) {
      _showSnack('El correo no coincide con el registro oficial.', Colors.orange);
      return;
    }

    // Si coinciden, seguimos con el envío del OTP...
    FocusScope.of(context).unfocus(); // Ocultar teclado
    
    final exito = await provider.sendOtp(correoOficial); // Usamos el oficial limpio

    if (exito) {
      _showSnack('¡Código enviado! Revisa tu correo.', Colors.green);
    } else {
      _showSnack(provider.errorMessage ?? 'Error al enviar código', Colors.red);
    }
  }

  // Paso 2: Validar Código
  void _validateCode() async {
    if (codeCtrl.text.trim().isEmpty) return;

    final provider = Provider.of<AuthProvider>(context, listen: false);
    
    final exito = await provider.verifyOtp(
      emailVerifyCtrl.text.trim(), 
      codeCtrl.text.trim()
    );

    if (exito) {
      _showSnack('Código correcto.', Colors.green);
    } else {
      _showSnack(provider.errorMessage ?? 'Código incorrecto', Colors.red);
    }
  }

  // Paso 3: Registro Final
// Paso 3: Guardar en TU Base de Datos SQL
  void _finalizeRegister() async {
    print("--- INTENTANDO FINALIZAR REGISTRO ---"); // 🔍 DEBUG

    // 1. Validar formulario (Contraseñas iguales, min 6 caracteres)
    if (!_formKey.currentState!.validate()) {
      print("❌ Error de validación en el formulario (revisar campos en rojo)");
      return;
    }

    final provider = Provider.of<AuthProvider>(context, listen: false);
    final u = provider.foundUser;

    if (u == null) {
      print("❌ Error: No hay datos de usuario en memoria");
      _showSnack('Error: Reinicia el proceso', Colors.red);
      return;
    }

    // 2. Extraer datos usando las LLAVES CORRECTAS (Mayúsculas)
    // Ya confirmamos que tu API devuelve: MATRICULA, NOMBRE, APELLIDOS, LeNombreEscuelaOficial...
    
    final id = u['MATRICULA']?.toString() ?? 
               u['NUMEMPLEADO']?.toString() ?? 
               matriculaCtrl.text; // Fallback al input

    // Nombre Completo
    final nombreStr = u['NOMBRE'] ?? u['NombreCompleto'] ?? '';
    final apellidoStr = u['APELLIDOS'] ?? '';
    final nombreCompleto = '$nombreStr $apellidoStr'.trim();

    // Carrera
    final carrera = u['LeNombreEscuelaOficial'] ?? 
                    u['CARRERA'] ?? 
                    'No especificada';

    // Correo
    final correo = u['CORREO_INSTITUCIONAL'] ?? 
                   u['CORREO_PERSONAL'] ?? 
                   u['CORREO'] ?? 
                   '';

    // Rol (Deducción simple)
    // Si tiene clave de empleado o el ID no parece matrícula de alumno
    int rol = 3; // Estudiante
    if (u.containsKey('NUMEMPLEADO') || (u['type'] == 'EMPLEADO')) {
      rol = 1; // Preceptor/Empleado
    }

    print("✅ Datos preparados para enviar:");
    print("   ID: $id");
    print("   Nombre: $nombreCompleto");
    print("   Carrera: $carrera");
    print("   Correo: $correo");
    print("   Rol: $rol");

    // 3. Llamar al Provider
    final exito = await provider.register(
      usuarioID: id, 
      password: passCtrl.text.trim(), 
      idRol: rol,
      nombre: nombreCompleto,
      carrera: carrera, 
      correo: correo
    );

    if (!mounted) return;

    if (exito) {
      print("🎉 REGISTRO EXITOSO");
      _showSnack('¡Cuenta creada con éxito! Tus datos han sido sincronizados.', Colors.green);
      Navigator.pop(context); // Regresar al Login
    } else {
      print("❌ FALLÓ EL REGISTRO: ${provider.errorMessage}");
      _showSnack(provider.errorMessage ?? 'Error al registrar', Colors.red);
    }
  }

  void _showSnack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: color)
    );
  }

  // --- UI ---
  @override
  Widget build(BuildContext context) {
    // ✅ ESCUCHAMOS AL PROVIDER
    final provider = context.watch<AuthProvider>();
    final currentStep = provider.currentStep;
    final isLoading = provider.isLoading;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () {
            // ✅ Navegación controlada por el Provider
            if (currentStep > 0) {
              provider.prevStep();
            } else {
              Navigator.pop(context);
            }
          },
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 20),
        child: Column(
          children: [
             Image.asset('assets/logoulv.png', height: 100),
             const SizedBox(height: 10),
             const Text('HOGAR DE VARONES\nUNIVERSITARIOS', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
             const SizedBox(height: 25),

             Container(
               margin: const EdgeInsets.symmetric(horizontal: 20),
               padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 20),
               decoration: BoxDecoration(
                 color: const Color(0xFF002D62),
                 borderRadius: BorderRadius.circular(30)
               ),
               child: isLoading 
                 ? const Center(child: CircularProgressIndicator(color: Colors.white))
                 : Form(key: _formKey, child: _buildStepContent(provider)), // Pasamos el provider
             )
          ],
        ),
      ),
    );
  }

  Widget _buildStepContent(AuthProvider provider) {
    switch (provider.currentStep) {
      case 0: return _step0Search();
      case 1: return _step1Verify(provider.foundUser!); // Pasamos el usuario encontrado
      case 2: return _step2Code(provider.foundUser!);
      case 3: return _step3Pass();
      default: return Container();
    }
  }

  // UI Pasos
  Widget _step0Search() {
    return Column(
      children: [
        const Text('Registro', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 20),
        _field(matriculaCtrl, 'Matrícula / No. Empleado', Icons.person_search),
        const SizedBox(height: 20),
        _btn('BUSCAR', _searchUser)
      ],
    );
  }

Widget _step1Verify(Map<String, dynamic> u) {
    // 1. NOMBRE (Concatenamos NOMBRE + APELLIDOS)
    final nombre = '${u['NOMBRE'] ?? ''} ${u['APELLIDOS'] ?? ''}';

    // 2. ID (Usamos la llave exacta del JSON)
    final id = u['MATRICULA'] ?? u['NUMEMPLEADO'] ?? 'ID no encontrado';

    // 3. CARRERA (La llave exacta que viene en tu JSON)
    final carrera = u['LeNombreEscuelaOficial'] ?? 
                    u['CARRERA'] ?? 
                    'Carrera no especificada';

    // 4. CORREO (La llave exacta)
    final correoRaw = u['CORREO_INSTITUCIONAL'] ?? u['CORREO_PERSONAL'] ?? '';
    final correoString = correoRaw.toString().trim();

    // Enmascarado (Mostrar solo inicio)
    String correoMask = '****';
    if (correoString.isNotEmpty && correoString.length > 3) {
      correoMask = '${correoString.substring(0, 3)}****'; 
      // Ejemplo: emi****
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Center(child: Text('¿Eres tú?', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold))),
        const SizedBox(height: 15),
        
        _row('Nombre:', nombre),
        _row('ID:', id.toString()),
        _row('Carrera:', carrera), // ¡Ahora sí debe salir!
        _row('Correo:', correoMask), 
        
        const SizedBox(height: 20),
        const Text('Confirma tu correo completo:', style: TextStyle(color: Colors.white70)),
        const SizedBox(height: 10),
        _field(emailVerifyCtrl, 'Correo Institucional', Icons.email),
        const SizedBox(height: 20),
        _btn('ES MI CORREO', _verifyEmail)
      ],
    );
  }

  Widget _step2Code(Map<String, dynamic> u) {
    final correo = u['correo'] ?? u['Correo'] ?? '';
    return Column(
      children: [
        const Icon(Icons.mark_email_read, color: Colors.white, size: 60),
        const SizedBox(height: 20),
        Text('Código enviado a:\n$correo', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white)),
        const SizedBox(height: 20),
        _field(codeCtrl, 'Código (1234)', Icons.pin, isNumber: true),
        const SizedBox(height: 20),
        _btn('VALIDAR', _validateCode)
      ],
    );
  }

  Widget _step3Pass() {
    return Column(
      children: [
        const Text('Crea tu Contraseña', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 20),
        _passField(passCtrl, 'Contraseña', _obscurePass, () => setState(()=>_obscurePass=!_obscurePass)),
        const SizedBox(height: 15),
        _passField(confirmPassCtrl, 'Confirmar Contraseña', _obscureConfirm, () => setState(()=>_obscureConfirm=!_obscureConfirm)),
        const SizedBox(height: 30),
        _btn('FINALIZAR REGISTRO', _finalizeRegister)
      ],
    );
  }

  // Widgets pequeños (Se mantienen igual)
  Widget _row(String l, String v) => Padding(padding: const EdgeInsets.only(bottom: 5), child: Row(children: [Text('$l ', style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.bold)), Expanded(child: Text(v, style: const TextStyle(color: Colors.white)))]));
  
  Widget _field(TextEditingController c, String l, IconData i, {bool isNumber = false}) {
    return TextFormField(
      controller: c, keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      decoration: InputDecoration(filled: true, fillColor: Colors.white, prefixIcon: Icon(i), labelText: l, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)))
    );
  }

  Widget _passField(TextEditingController c, String l, bool obs, VoidCallback toggle) {
    return TextFormField(
      controller: c, obscureText: obs,
      validator: (v) {
        if (v == null || v.isEmpty) return 'Requerido';
        if (l.contains('Confirmar') && v != passCtrl.text) return 'No coinciden';
        if (v.length < 6) return 'Mínimo 6 caracteres';
        return null;
      },
      decoration: InputDecoration(
        filled: true, fillColor: Colors.white, prefixIcon: const Icon(Icons.lock), labelText: l,
        suffixIcon: IconButton(icon: Icon(obs ? Icons.visibility_off : Icons.visibility), onPressed: toggle),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))
      )
    );
  }

  Widget _btn(String t, VoidCallback p) => SizedBox(width: double.infinity, child: ElevatedButton(onPressed: p, style: ElevatedButton.styleFrom(backgroundColor: Colors.yellow[700], foregroundColor: Colors.black, padding: const EdgeInsets.symmetric(vertical: 15)), child: Text(t, style: const TextStyle(fontWeight: FontWeight.bold))));
}