
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config/supabase_config.dart';
import 'theme/app_theme.dart';
import 'screens/login_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: SupabaseConfig.url,
    publishableKey: SupabaseConfig.publishableKey,
  );

  runApp(const SigceApp());
}

class SigceApp extends StatelessWidget {
  const SigceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SIGCE',
      debugShowCheckedModeBanner: false,

      // TEMA GENERAL DEL SISTEMA
      theme: AppTheme.lightTheme,

      // CONFIGURACIÓN DEL IDIOMA ESPAÑOL
      locale: const Locale('es', 'MX'),

      // IDIOMAS COMPATIBLES
      supportedLocales: const [
        Locale('es', 'MX'),
        Locale('es'),
        Locale('en', 'US'),
      ],

      // TRADUCCIÓN DE COMPONENTES DE FLUTTER
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],

      // PANTALLA DE INICIO DE SESIÓN
      home: const LoginScreen(),
    );
  }
}

class InicioPage extends StatelessWidget {
  const InicioPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('SIGCE'),
        backgroundColor: const Color(0xFF008F72),
        foregroundColor: Colors.white,
      ),
      body: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.school,
              size: 100,
              color: Color(0xFF008F72),
            ),
            SizedBox(height: 20),
            Text(
              'Bienvenido a SIGCE',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 10),
            Text(
              'Sistema Integral de Gestión y Control Escolar',
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 20),
            Icon(
              Icons.check_circle,
              color: Colors.green,
              size: 35,
            ),
            Text('Cliente Supabase inicializado'),
          ],
        ),
      ),
    );
  }
}
