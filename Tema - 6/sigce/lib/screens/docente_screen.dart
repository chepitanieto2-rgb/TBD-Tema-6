
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'login_screen.dart';

class DocenteScreen extends StatelessWidget {
  const DocenteScreen({super.key});

  static const Color azul = Color(0xFF153C70);
  static const Color fondo = Color(0xFFF1F5F9);

  // ==========================================
  // CERRAR SESIÓN
  // ==========================================

  Future<void> _cerrarSesion(BuildContext context) async {
    try {
      await Supabase.instance.client.auth.signOut();

      if (!context.mounted) return;

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => const LoginScreen(),
        ),
            (route) => false,
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No fue posible cerrar la sesión.',
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // ==========================================
  // PRÓXIMAS FUNCIONALIDADES
  // ==========================================

  Widget _funcionalidad(
      IconData icono,
      String texto,
      ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Icon(
            icono,
            color: azul,
            size: 25,
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Text(
              texto,
              style: const TextStyle(
                fontSize: 15,
                color: Color(0xFF475569),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // INTERFAZ DEL MÓDULO DOCENTE
  // ==========================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: fondo,

      // ENCABEZADO INSTITUCIONAL

      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: azul,
        foregroundColor: Colors.white,

        title: const Text(
          'SIGCE | Portal docente',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),

        actions: [
          IconButton(
            tooltip: 'Cerrar sesión',
            onPressed: () => _cerrarSesion(context),
            icon: const Icon(Icons.logout),
          ),
          const SizedBox(width: 10),
        ],
      ),

      // CONTENIDO PRINCIPAL

      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    padding: const EdgeInsets.all(24),

                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight > 48
                            ? constraints.maxHeight - 48
                            : 0,
                      ),

                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            maxWidth: 650,
                          ),

                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [

                              // ICONO PRINCIPAL

                              Container(
                                width: 110,
                                height: 110,

                                decoration: const BoxDecoration(
                                  color: Color(0xFFE3EDF9),
                                  shape: BoxShape.circle,
                                ),

                                child: const Icon(
                                  Icons.construction,
                                  size: 60,
                                  color: azul,
                                ),
                              ),

                              const SizedBox(height: 20),

                              const Text(
                                'Módulo docente',
                                textAlign: TextAlign.center,

                                style: TextStyle(
                                  fontSize: 30,
                                  fontWeight: FontWeight.bold,
                                  color: azul,
                                ),
                              ),

                              const SizedBox(height: 12),

                              // ESTADO DEL MÓDULO

                              Container(
                                padding:
                                const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 8,
                                ),

                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFF3CD),
                                  borderRadius:
                                  BorderRadius.circular(25),
                                ),

                                child: const Text(
                                  'EN DESARROLLO',

                                  style: TextStyle(
                                    color: Color(0xFF946200),
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 1,
                                  ),
                                ),
                              ),

                              const SizedBox(height: 22),

                              const Text(
                                '¡Próximamente disponible!',
                                textAlign: TextAlign.center,

                                style: TextStyle(
                                  fontSize: 23,
                                  fontWeight: FontWeight.bold,
                                  color: azul,
                                ),
                              ),

                              const SizedBox(height: 12),

                              const Text(
                                'Estamos trabajando en la '
                                    'implementación de nuevas '
                                    'funcionalidades para facilitar '
                                    'la gestión académica y el '
                                    'control escolar.',
                                textAlign: TextAlign.center,

                                style: TextStyle(
                                  fontSize: 16,
                                  height: 1.6,
                                  color: Color(0xFF64748B),
                                ),
                              ),

                              const SizedBox(height: 25),

                              // TARJETA DE FUNCIONALIDADES

                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(22),

                                decoration: BoxDecoration(
                                  color: Colors.white,

                                  borderRadius:
                                  BorderRadius.circular(15),

                                  border: Border.all(
                                    color: const Color(0xFFD5DFEB),
                                  ),
                                ),

                                child: Column(
                                  crossAxisAlignment:
                                  CrossAxisAlignment.start,

                                  children: [
                                    const Text(
                                      'Próximas funcionalidades',

                                      style: TextStyle(
                                        fontSize: 19,
                                        color: azul,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),

                                    const SizedBox(height: 8),
                                    const Divider(),

                                    _funcionalidad(
                                      Icons.groups,
                                      'Consulta de grupos y estudiantes',
                                    ),

                                    _funcionalidad(
                                      Icons.fact_check,
                                      'Registro y control de asistencias',
                                    ),

                                    _funcionalidad(
                                      Icons.qr_code_scanner,
                                      'Lectura de credenciales digitales',
                                    ),

                                    _funcionalidad(
                                      Icons.face,
                                      'Verificación de identidad',
                                    ),

                                    _funcionalidad(
                                      Icons.assessment,
                                      'Consulta de reportes académicos',
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(height: 22),

                              const Text(
                                'Gracias por su comprensión.',
                                textAlign: TextAlign.center,

                                style: TextStyle(
                                  color: Color(0xFF64748B),
                                  fontSize: 14,
                                ),
                              ),

                              const SizedBox(height: 20),

                              // BOTÓN CERRAR SESIÓN

                              ElevatedButton.icon(
                                onPressed: () =>
                                    _cerrarSesion(context),

                                icon: const Icon(Icons.logout),

                                label: const Text('Cerrar sesión'),

                                style: ElevatedButton.styleFrom(
                                  backgroundColor: azul,
                                  foregroundColor: Colors.white,

                                  padding:
                                  const EdgeInsets.symmetric(
                                    horizontal: 30,
                                    vertical: 18,
                                  ),

                                  shape: RoundedRectangleBorder(
                                    borderRadius:
                                    BorderRadius.circular(8),
                                  ),
                                ),
                              ),

                              const SizedBox(height: 10),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            // PIE DE PÁGINA

            Container(
              width: double.infinity,
              color: azul,
              padding: const EdgeInsets.all(14),

              child: const Text(
                'SIGCE © 2026 | Sistema Integral de '
                    'Gestión y Control Escolar',

                textAlign: TextAlign.center,

                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
