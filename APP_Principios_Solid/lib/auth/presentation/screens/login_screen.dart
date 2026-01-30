import 'package:flutter/material.dart';
import 'package:gestion_dormitorios/providers/user_provider.dart';
import 'package:provider/provider.dart';

// 1. IMPORTS NUEVOS (Arquitectura SOLID)
// Asegúrate de que las rutas sean correctas según tu estructura de carpetas
import '../../presentation/auth_provider.dart'; 

// 2. IMPORTS DE PANTALLAS (Estos se mantienen igual)
import 'package:gestion_dormitorios/Estudiantes/screens/home_screen.dart';
import 'package:gestion_dormitorios/Administrador/Preceptor/screens/dashboard_preceptor_screen.dart';
import 'package:gestion_dormitorios/Administrador/Monitor/screens/dashboard_monitor_screen.dart';
import 'package:gestion_dormitorios/auth/presentation/screens/registro_screen.dart';
import 'package:gestion_dormitorios/recuperar_password_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController matriculaController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  

  bool _obscurePassword = true; 

  Future<void> _login() async {
    final usuarioID = matriculaController.text.trim(); 
    final password = passwordController.text.trim();

    if (usuarioID.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Por favor, ingresa usuario y contraseña')));
      return;
    }

    FocusScope.of(context).unfocus();

    // 1. Llamamos al AuthProvider
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final exito = await authProvider.login(usuarioID, password);

    if (!mounted) return;

    if (exito) {
      // ✅ PASO CRÍTICO NUEVO: 
      // Obtenemos los datos que bajó el AuthProvider y se los pasamos al UserProvider
      final authUser = authProvider.currentUser;
      final userProvider = Provider.of<UserProvider>(context, listen: false);

      if (authUser != null) {
        // Llenamos el UserProvider manualmente con los datos del AuthUser
        userProvider.setUser({
          'UsuarioID': authUser.usuarioID,
          'NombreCompleto': authUser.nombreCompleto, // ¡Aquí va el nombre!
          'IdRol': authUser.idRol,
          'Carrera': authUser.carrera,
          'Correo': authUser.correo,
          // Mapea los demás campos si los tienes en tu AuthUser
          // 'IdCuarto': authUser.idCuarto, etc...
        });
      }

      // Navegación (Esto ya lo tenías)
      final rol = authUser?.idRol;
      if (rol == 1) { 
        Navigator.pushReplacementNamed(context, '/home_preceptor');
      } else if (rol == 2) { 
        Navigator.pushReplacementNamed(context, '/home_monitor');
      } else if (rol == 3) { 
        Navigator.pushReplacementNamed(context, '/home'); // Home Estudiante
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(authProvider.errorMessage ?? 'Credenciales incorrectas'), backgroundColor: Colors.orange),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // ✅ NUEVO: Escuchamos el estado de carga desde el Provider
    // Usamos 'select' para que solo reconstruya si cambia 'isLoading'
    final isLoading = context.select((AuthProvider p) => p.isLoading);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea( 
        child: Center( 
          child: SingleChildScrollView( 
            padding: const EdgeInsets.symmetric(horizontal: 24.0), 
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center, 
              children: [
                Image.asset('assets/logoulv.png', height: 100, color: isDark ? Colors.white : null),
                const SizedBox(height: 16),
                Text('HOGAR DE VARONES UNIVERSITARIOS',
                  textAlign: TextAlign.center, 
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: theme.textTheme.bodyMedium?.color)),
                const SizedBox(height: 32),

                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceVariant, 
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 10,
                        offset: const Offset(0, 4)
                      )
                    ]
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min, 
                    children: [
                      Text('Iniciar sesión', 
                        style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)
                      ),
                      const SizedBox(height: 24),
                      _buildTextField(
                        controller: matriculaController, 
                        hint: 'Usuario (Matrícula/Clave)', 
                        icon: Icons.person_outline, 
                        isDark: isDark
                      ),
                      const SizedBox(height: 16),
                      _buildTextField(
                        controller: passwordController, 
                        hint: 'Contraseña', 
                        icon: Icons.lock_outline, 
                        isPassword: _obscurePassword,
                        isDark: isDark,
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                            color: isDark ? Colors.white70 : Colors.black54,
                          ),
                          onPressed: () {
                            setState(() {
                              _obscurePassword = !_obscurePassword;
                            });
                          },
                        ),
                      ),
                      
                      const SizedBox(height: 24), 

                      // 1. EL BOTÓN PRINCIPAL (ACCEDER)
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                              backgroundColor: theme.colorScheme.primary, 
                              foregroundColor: theme.colorScheme.onPrimary, 
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)) 
                          ),
                          // Bloqueamos el botón si está cargando
                          onPressed: isLoading ? null : _login,
                          child: isLoading
                              ? SizedBox( 
                                  height: 24, 
                                  width: 24, 
                                  child: CircularProgressIndicator(
                                    color: theme.colorScheme.onPrimary, 
                                    strokeWidth: 3
                                  )
                                )
                              : const Text('ACCEDER', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        ),
                      ),

                      const SizedBox(height: 16), 

                      // 2. RECUPERAR CONTRASEÑA
                      TextButton(
                        onPressed: () {
                          Navigator.push(context, MaterialPageRoute(builder: (_) => const RecuperarPasswordScreen()));
                        },
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          foregroundColor: Colors.grey[700], 
                        ),
                        child: const Text(
                          '¿Olvidaste tu contraseña?',
                          style: TextStyle(
                            fontWeight: FontWeight.w500,
                            decoration: TextDecoration.underline,
                            fontSize: 14,
                          ),
                        ),
                      ),

                      const SizedBox(height: 8), 

                      // 3. REGISTRO
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '¿Eres nuevo? ',
                            style: TextStyle(
                                color: isDark ? Colors.white70 : Colors.black54),
                          ),
                          GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (context) => const RegistroScreen()),
                              );
                            },
                            child: Text(
                              'Regístrate aquí',
                              style: TextStyle(
                                color: theme.colorScheme.primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Este widget auxiliar se queda igual
  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    required bool isDark,
    bool isPassword = false,
    Widget? suffixIcon, 
  }) {
    final theme = Theme.of(context);
    return TextFormField( 
      controller: controller,
      obscureText: isPassword,
      style: TextStyle(color: theme.textTheme.bodyMedium?.color), 
      keyboardType: isPassword ? TextInputType.visiblePassword : TextInputType.text,
      textInputAction: isPassword ? TextInputAction.done : TextInputAction.next, 
      decoration: InputDecoration(
        prefixIcon: Icon(icon, color: theme.iconTheme.color?.withOpacity(0.7)),
        suffixIcon: suffixIcon, 
        filled: true,
        fillColor: isDark ? Colors.black.withOpacity(0.15) : Colors.grey.shade200, 
        hintText: hint,
        hintStyle: TextStyle(color: isDark ? Colors.white54 : Colors.black54),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none, 
        ),
        enabledBorder: OutlineInputBorder(
           borderRadius: BorderRadius.circular(12),
           borderSide: BorderSide(color: Colors.grey.shade400.withOpacity(0.5)), 
        ),
         focusedBorder: OutlineInputBorder(
           borderRadius: BorderRadius.circular(12),
           borderSide: BorderSide(color: theme.colorScheme.primary, width: 2), 
        ),
      ),
    );
  }
}