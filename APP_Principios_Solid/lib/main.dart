import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/date_symbol_data_local.dart';

// --- TUS PROVIDERS EXISTENTES ---
import 'providers/theme_provider.dart';
import 'providers/user_provider.dart';

// --- NUEVOS IMPORTS (SOLID) ---
// Ajusta las rutas si tu estructura de carpetas es diferente
import 'core/api/api_client.dart';
import 'auth/data/auth_repository_impl.dart';
import 'auth/presentation/auth_provider.dart';

// --- PANTALLAS ---
import 'auth/presentation/screens/login_screen.dart'; // Asegúrate que apunte a la nueva ruta
import 'Estudiantes/screens/home_screen.dart';
import 'Administrador/Preceptor/screens/dashboard_preceptor_screen.dart';
import 'Administrador/Monitor/screens/dashboard_monitor_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es', null);

  // -----------------------------------------------------------
  // 1. INYECCIÓN DE DEPENDENCIAS (NIVEL BAJO)
  // -----------------------------------------------------------
  
  // A. Creamos el cliente HTTP (Core)
  final apiClient = ApiClient();
  
  // B. Creamos el Repositorio inyectándole el cliente (Data)
  final authRepository = AuthRepositoryImpl(apiClient);

  runApp(
    MultiProvider(
      providers: [
        // -------------------------------------------------------
        // 2. INYECCIÓN DE DEPENDENCIAS (NIVEL ALTO - PROVIDERS)
        // -------------------------------------------------------
        
        // C. Tu ThemeProvider existente
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        
        // D. Tu UserProvider existente (Lo dejamos para no romper otras pantallas)
        ChangeNotifierProvider(create: (_) => UserProvider()),

        // E. ✅ EL NUEVO AUTH PROVIDER (Aquí inyectamos el repositorio)
        ChangeNotifierProvider(
          create: (_) => AuthProvider(authRepository),
        ),
      ],
      child: const GestionDormitoriosApp(),
    ),
  );
}

class GestionDormitoriosApp extends StatelessWidget {
  const GestionDormitoriosApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Usamos watch en lugar de Provider.of para escuchar cambios de tema
    final themeProvider = Provider.of<ThemeProvider>(context);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'HVU - ULV',

      themeMode: themeProvider.themeMode,
      theme: themeProvider.lightTheme,
      darkTheme: themeProvider.darkTheme,

      initialRoute: '/',

      routes: {
        '/': (context) => const LoginScreen(),
        '/home': (context) => const HomeScreen(),
        '/home_preceptor': (context) => const DashboardPreceptorScreen(),
        '/home_monitor': (context) => const DashboardMonitorScreen(),
      },
    );
  }
}