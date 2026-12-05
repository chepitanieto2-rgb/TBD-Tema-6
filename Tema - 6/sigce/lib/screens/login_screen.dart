import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/auth_service.dart';
import 'alumno_screen.dart';
import 'admin_screen.dart';
import 'docente_screen.dart';
import 'registro_alumno_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();

  final _correoController = TextEditingController();
  final _passwordController = TextEditingController();

  final AuthService _authService = AuthService();

  static const Color azulInstitucional = Color(0xFF0B528B);

  String? _rolSeleccionado;
  String? _mensajeError;

  bool _ocultarPassword = true;
  bool _cargando = false;

  // Proceso de autenticación
  Future<void> _iniciarSesion() async {
    if (_cargando) return;

    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _cargando = true;
      _mensajeError = null;
    });

    try {
      final perfil = await _authService.iniciarSesion(
        correo: _correoController.text,
        password: _passwordController.text,
      );

      String rolReal = '';

      if (perfil.esAdministrador) {
        rolReal = 'administrador';
      } else if (perfil.esDocente) {
        rolReal = 'docente';
      } else if (perfil.esAlumno) {
        rolReal = 'alumno';
      }

      // Comparar el rol seleccionado con el registrado
      if (rolReal != _rolSeleccionado) {
        await _authService.cerrarSesion();

        if (!mounted) return;

        setState(() {
          _mensajeError =
          'El rol seleccionado no corresponde a tu cuenta.';
        });

        return;
      }

      if (!mounted) {
        await _authService.cerrarSesion();
        return;
      }

      _passwordController.clear();

      // Acceso al módulo del estudiante
      if (rolReal == 'alumno') {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (_) => const AlumnoScreen(),
          ),
              (route) => false,
        );

        return;
      }

      // Acceso al módulo administrativo
      if (rolReal == 'administrador') {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const AdminScreen()),
              (route) => false,
        );
        return;
      }

      // Acceso al módulo docente
      if (rolReal == 'docente') {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const DocenteScreen()),
              (route) => false,
        );
        return;
      }

      await _authService.cerrarSesion();
      if (!mounted) return;
      setState(() {
        _mensajeError = 'Rol de acceso no reconocido.';
      });

    } on AuthException catch (_) {
      if (!mounted) return;

      setState(() {
        _mensajeError =
        'No fue posible iniciar sesión. Verifica tus credenciales.';
      });

    } catch (_) {
      if (!mounted) return;

      setState(() {
        _mensajeError =
        'No fue posible validar el acceso al sistema.';
      });

    } finally {
      if (mounted) {
        setState(() {
          _cargando = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _correoController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // Diseño de los campos
  InputDecoration _decoracionCampo({
    required String etiqueta,
    required IconData icono,
    Widget? iconoFinal,
  }) {
    return InputDecoration(
      labelText: etiqueta,
      filled: true,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 12, vertical: 12,
      ),
      fillColor: const Color(0xFFF4F6F8),

      prefixIcon: Icon(
        icono,
        color: azulInstitucional,
      ),

      suffixIcon: iconoFinal,

      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
      ),

      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(
          color: Color(0xFFCBD5E1),
        ),
      ),

      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(
          color: azulInstitucional,
          width: 2,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final altura = MediaQuery.sizeOf(context).height;
    final compacto = altura < 760;

    return Scaffold(
      backgroundColor: Colors.white,

      body: SafeArea(
        child: Column(
          children: [

            // Encabezado institucional
            Container(
              height: compacto ? 32 : 60,
              width: double.infinity,
              color: azulInstitucional,
            ),

            // Contenido principal
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: compacto ? 8 : 24,
                  ),

                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: 380,
                    ),

                    child: Form(
                      key: _formKey,

                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment:
                        CrossAxisAlignment.stretch,

                        children: [

                          // Logotipo institucional
                          Icon(
                            Icons.school_rounded,
                            size: compacto ? 100 : 120,
                            color: azulInstitucional,
                          ),

                          const SizedBox(height: 8),

                          Text(
                            'SIGCE',
                            textAlign: TextAlign.center,

                            style: TextStyle(
                              fontSize: compacto ? 28 : 36,
                              fontWeight: FontWeight.bold,
                              color: azulInstitucional,
                            ),
                          ),

                          const Text(
                            'Sistema Integral de Gestión\n'
                                'y Control Escolar',

                            textAlign: TextAlign.center,

                            style: TextStyle(
                              fontSize: 15,
                              color: Color(0xFF334155),
                            ),
                          ),

                          SizedBox(height: compacto ? 16 : 35),

                          // Campo de usuario
                          TextFormField(
                            controller: _correoController,
                            enabled: !_cargando,

                            keyboardType:
                            TextInputType.emailAddress,

                            decoration: _decoracionCampo(
                              etiqueta: 'Usuario',
                              icono: Icons.person_outline,
                            ),

                            validator: (valor) {
                              if (valor == null ||
                                  valor.trim().isEmpty) {
                                return 'Ingresa tu correo electrónico';
                              }

                              final formato = RegExp(
                                r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                              );

                              if (!formato.hasMatch(valor.trim())) {
                                return 'Ingresa un correo válido';
                              }

                              return null;
                            },
                          ),

                          SizedBox(height: compacto ? 10 : 18),

                          // Campo de contraseña
                          TextFormField(
                            controller: _passwordController,
                            enabled: !_cargando,
                            obscureText: _ocultarPassword,

                            decoration: _decoracionCampo(
                              etiqueta: 'Contraseña',
                              icono: Icons.lock_outline,

                              iconoFinal: IconButton(
                                tooltip: _ocultarPassword
                                    ? 'Mostrar contraseña'
                                    : 'Ocultar contraseña',

                                icon: Icon(
                                  _ocultarPassword
                                      ? Icons.visibility_off
                                      : Icons.visibility,
                                ),

                                onPressed: () {
                                  setState(() {
                                    _ocultarPassword =
                                    !_ocultarPassword;
                                  });
                                },
                              ),
                            ),

                            validator: (valor) {
                              if (valor == null ||
                                  valor.isEmpty) {
                                return 'Ingresa tu contraseña';
                              }

                              return null;
                            },
                          ),

                          SizedBox(height: compacto ? 12 : 22),

                          // Etiqueta del selector de roles
                          const Text(
                            'Rol de acceso',

                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF334155),
                            ),
                          ),

                          const SizedBox(height: 8),

                          // Lista desplegable de roles
                          DropdownButtonFormField<String>(
                            initialValue: _rolSeleccionado,
                            isExpanded: true,

                            decoration: _decoracionCampo(
                              etiqueta: 'Seleccione un rol',
                              icono: Icons.groups_outlined,
                            ),

                            items: const [
                              DropdownMenuItem(
                                value: 'administrador',
                                child: Text('Administrador'),
                              ),

                              DropdownMenuItem(
                                value: 'docente',
                                child: Text('Docente'),
                              ),

                              DropdownMenuItem(
                                value: 'alumno',
                                child: Text('Alumno'),
                              ),
                            ],

                            onChanged: _cargando
                                ? null
                                : (valor) {
                              setState(() {
                                _rolSeleccionado = valor;
                              });
                            },

                            validator: (valor) {
                              if (valor == null) {
                                return 'Selecciona un rol de acceso';
                              }

                              return null;
                            },
                          ),

                          // Mensajes de error
                          if (_mensajeError != null) ...[
                            const SizedBox(height: 16),

                            Container(
                              padding: const EdgeInsets.all(12),

                              decoration: BoxDecoration(
                                color: Colors.red.shade50,
                                borderRadius:
                                BorderRadius.circular(8),
                              ),

                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.error_outline,
                                    color: Colors.red,
                                  ),

                                  const SizedBox(width: 8),

                                  Expanded(
                                    child: Text(
                                      _mensajeError!,

                                      style: const TextStyle(
                                        color: Colors.red,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],

                          SizedBox(height: compacto ? 14 : 28),

                          // Botón de inicio de sesión
                          SizedBox(
                            height: compacto ? 46 : 52,

                            child: ElevatedButton(
                              onPressed: _cargando
                                  ? null
                                  : _iniciarSesion,

                              style: ElevatedButton.styleFrom(
                                backgroundColor:
                                azulInstitucional,

                                foregroundColor: Colors.white,

                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                  BorderRadius.circular(8),
                                ),
                              ),

                              child: _cargando
                                  ? const SizedBox(
                                height: 24,
                                width: 24,

                                child:
                                CircularProgressIndicator(
                                  strokeWidth: 3,
                                  color: azulInstitucional,
                                ),
                              )
                                  : const Row(
                                mainAxisAlignment:
                                MainAxisAlignment.center,

                                children: [
                                  Icon(Icons.login),

                                  SizedBox(width: 10),

                                  Text(
                                    'Iniciar sesión',

                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight:
                                      FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: _cargando ? null : () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const RegistroAlumnoScreen(),
                                ),
                              );
                            },
                            icon: const Icon(Icons.person_add_alt_1),
                            label: const Text('Registrarme como alumno'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: azulInstitucional,
                              minimumSize: const Size(0, 44),
                              side: const BorderSide(color: azulInstitucional),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),

                          SizedBox(height: compacto ? 10 : 20),

                          const Row(
                            mainAxisAlignment:
                            MainAxisAlignment.center,

                            children: [
                              Icon(
                                Icons.verified_user_outlined,
                                color: azulInstitucional,
                                size: 17,
                              ),

                              SizedBox(width: 6),

                              Text(
                                'Acceso seguro al sistema',

                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.blueGrey,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Pie de pantalla institucional
            Container(
              height: compacto ? 32 : 48,
              width: double.infinity,
              color: azulInstitucional,

              child: const Center(
                child: Text(
                  'SIGCE © 2026',

                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
