
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mime/mime.dart';

import '../services/registro_service.dart';
import '../services/foto_service.dart';
import 'camera_screen.dart';

class RegistroAlumnoScreen extends StatefulWidget {
  const RegistroAlumnoScreen({super.key});

  @override
  State<RegistroAlumnoScreen> createState() =>
      _RegistroAlumnoScreenState();
}

class _RegistroAlumnoScreenState
    extends State<RegistroAlumnoScreen> {
  static const Color azul = Color(0xFF0B528B);

  final _formKey = GlobalKey<FormState>();

  final RegistroService _service = RegistroService();
  final FotoService _fotoService = FotoService();

  // Controladores del formulario
  final _nombreController = TextEditingController();
  final _apellidosController = TextEditingController();
  final _telefonoController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmarController = TextEditingController();

  // Catálogos académicos
  List<Map<String, dynamic>> _carreras = [];
  List<Map<String, dynamic>> _grupos = [];
  List<int> _semestres = [];

  int? _carreraId;
  int? _semestre;
  int? _grupoId;

  // Fotografía
  XFile? _fotografia;
  Uint8List? _imagenBytes;

  // Estados del formulario
  bool _cargandoCatalogo = true;
  bool _cargandoGrupos = false;
  bool _guardando = false;
  bool _procesandoFoto = false;
  bool _ocultarPassword = true;
  bool _ocultarConfirmacion = true;

  String? _mensajeError;

  @override
  void initState() {
    super.initState();
    _cargarCarreras();
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _apellidosController.dispose();
    _telefonoController.dispose();
    _passwordController.dispose();
    _confirmarController.dispose();
    super.dispose();
  }

  // ==========================================
  // CONSULTAR CARRERAS
  // ==========================================

  Future<void> _cargarCarreras() async {
    setState(() {
      _cargandoCatalogo = true;
      _mensajeError = null;
    });

    try {
      final carreras = await _service.obtenerCarreras();

      if (!mounted) return;

      setState(() {
        _carreras = carreras;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _mensajeError =
        'No fue posible cargar las carreras.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _cargandoCatalogo = false;
        });
      }
    }
  }

  // ==========================================
  // SELECCIONAR CARRERA
  // ==========================================

  Future<void> _seleccionarCarrera(int? valor) async {
    setState(() {
      _carreraId = valor;
      _semestre = null;
      _grupoId = null;
      _semestres = [];
      _grupos = [];
      _mensajeError = null;
      _cargandoGrupos = valor != null;
    });

    if (valor == null) return;

    try {
      final grupos = await _service.obtenerGrupos(valor);

      final semestres = grupos
          .map((g) => (g['semestre'] as num).toInt())
          .toSet()
          .toList()
        ..sort();

      if (!mounted || _carreraId != valor) return;

      setState(() {
        _grupos = grupos;
        _semestres = semestres;
      });
    } catch (_) {
      if (!mounted || _carreraId != valor) return;

      setState(() {
        _mensajeError =
        'No fue posible cargar los grupos.';
      });
    } finally {
      if (mounted && _carreraId == valor) {
        setState(() {
          _cargandoGrupos = false;
        });
      }
    }
  }

  void _seleccionarSemestre(int? valor) {
    setState(() {
      _semestre = valor;
      _grupoId = null;
    });
  }

  List<Map<String, dynamic>> get _gruposFiltrados {
    return _grupos.where((grupo) {
      return grupo['semestre'] == _semestre;
    }).toList();
  }

  // ==========================================
  // VALIDAR Y MOSTRAR FOTOGRAFÍA
  // ==========================================

  Future<void> _prepararFotografia(XFile archivo) async {
    final bytes = await archivo.readAsBytes();

    if (bytes.length > 5 * 1024 * 1024) {
      throw Exception(
        'La fotografía no debe superar los 5 MB.',
      );
    }

    final tipoMime = lookupMimeType(
      '',
      headerBytes: bytes,
    );

    const formatosPermitidos = [
      'image/jpeg',
      'image/png',
      'image/webp',
    ];

    if (!formatosPermitidos.contains(tipoMime)) {
      throw Exception(
        'Selecciona una imagen JPG, JPEG, PNG o WEBP.',
      );
    }

    if (!mounted) return;

    setState(() {
      _fotografia = archivo;
      _imagenBytes = bytes;
      _mensajeError = null;
    });
  }

  // ==========================================
  // CARGAR FOTOGRAFÍA DESDE EL DISPOSITIVO
  // ==========================================

  Future<void> _cargarFotografia() async {
    if (_guardando || _procesandoFoto) return;

    setState(() {
      _procesandoFoto = true;
      _mensajeError = null;
    });

    try {
      final archivo =
      await _fotoService.seleccionarFoto();

      if (archivo != null && mounted) {
        await _prepararFotografia(archivo);
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _mensajeError = e.toString().replaceFirst(
          'Exception: ',
          '',
        );
      });
    } finally {
      if (mounted) {
        setState(() {
          _procesandoFoto = false;
        });
      }
    }
  }

  // ==========================================
  // CAPTURAR FOTOGRAFÍA CON LA CÁMARA
  // ==========================================

  Future<void> _tomarFotografia() async {
    if (_guardando || _procesandoFoto) return;

    setState(() {
      _procesandoFoto = true;
      _mensajeError = null;
    });

    try {
      final archivo =
      await Navigator.of(context).push<XFile>(
        MaterialPageRoute(
          builder: (_) => const CameraScreen(),
        ),
      );

      if (archivo != null && mounted) {
        await _prepararFotografia(archivo);
      }
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _mensajeError =
        'No fue posible utilizar la fotografía. '
            'Verifica la cámara y el formato de la imagen.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _procesandoFoto = false;
        });
      }
    }
  }

  // ==========================================
  // QUITAR FOTOGRAFÍA
  // ==========================================

  void _quitarFotografia() {
    setState(() {
      _fotografia = null;
      _imagenBytes = null;
      _mensajeError = null;
    });
  }

  // ==========================================
  // REGISTRAR ALUMNO
  // ==========================================

  Future<void> _registrarAlumno() async {
    if (_guardando || _procesandoFoto) return;

    if (!_formKey.currentState!.validate()) return;

    if (_grupoId == null) {
      setState(() {
        _mensajeError = 'Selecciona un grupo.';
      });
      return;
    }

    setState(() {
      _guardando = true;
      _mensajeError = null;
    });

    try {
      // Registrar mediante la Edge Function
      final respuesta = await _service.registrarAlumno(
        nombre: _nombreController.text,
        apellidos: _apellidosController.text,
        password: _passwordController.text,
        telefono: _telefonoController.text,
        grupoId: _grupoId!,
      );

      // Obtener matrícula y correo automáticos
      final matricula = respuesta['matricula']!;
      final correo = respuesta['correo']!;

      String mensaje =
          'Tu cuenta ha sido creada correctamente.\n\n'
          'Número de control: $matricula\n'
          'Correo institucional: $correo\n\n'
          'La credencial será generada por el administrador.';

      // Guardar fotografía con la sesión del alumno
      if (_fotografia != null) {
        final auth = Supabase.instance.client.auth;

        try {
          final sesion = await auth.signInWithPassword(
            email: correo,
            password: _passwordController.text,
          );

          if (sesion.session == null ||
              sesion.user == null ||
              auth.currentUser?.id != sesion.user!.id) {
            throw Exception(
              'No se pudo autenticar la cuenta nueva.',
            );
          }

          await _fotoService.subirFoto(_fotografia!);

          mensaje +=
          '\n\nTu fotografía se guardó correctamente.';
        } catch (_) {
          mensaje +=
          '\n\nLa cuenta fue creada, pero no se pudo '
              'guardar la fotografía. Solicita apoyo '
              'al administrador.';
        } finally {
          if (auth.currentSession != null) {
            try {
              await auth.signOut();
            } catch (_) {
              mensaje +=
              '\n\nNo se pudo cerrar la sesión. '
                  'Revisa la sesión antes de continuar.';
            }
          }
        }
      }

      if (!mounted) return;

      // Mostrar confirmación de registro
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          icon: const Icon(
            Icons.check_circle,
            color: Colors.green,
            size: 65,
          ),
          title: const Text(
            'Registro exitoso',
            textAlign: TextAlign.center,
          ),
          content: SelectableText(
            mensaje,
            textAlign: TextAlign.center,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Aceptar'),
            ),
          ],
        ),
      );

      if (!mounted) return;

      Navigator.pop(context);
    } on AuthException catch (e) {
      if (!mounted) return;

      setState(() {
        _mensajeError = e.message;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _mensajeError =
        'No fue posible completar el proceso. '
            'Verifica si tu cuenta fue creada antes '
            'de reintentar.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _guardando = false;
        });
      }
    }
  }

  // ==========================================
  // DISEÑO DE LOS CAMPOS
  // ==========================================

  InputDecoration _decoracion(
      String etiqueta,
      IconData icono, {
        Widget? iconoFinal,
      }) {
    return InputDecoration(
      labelText: etiqueta,
      prefixIcon: Icon(
        icono,
        color: azul,
      ),
      suffixIcon: iconoFinal,
      filled: true,
      fillColor: const Color(0xFFF4F6F8),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 16,
      ),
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
          color: azul,
          width: 2,
        ),
      ),
    );
  }

  Widget _campo({
    required TextEditingController controller,
    required String etiqueta,
    required IconData icono,
    TextInputType? teclado,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      enabled: !_guardando,
      keyboardType: teclado,
      decoration: _decoracion(etiqueta, icono),
      validator: validator,
    );
  }

  String? _obligatorio(String? valor) {
    if (valor == null || valor.trim().isEmpty) {
      return 'Este campo es obligatorio';
    }

    return null;
  }

  Widget _tituloSeccion(
      String titulo,
      IconData icono,
      ) {
    return Row(
      children: [
        Icon(icono, color: azul),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            titulo,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: azul,
            ),
          ),
        ),
      ],
    );
  }

  // Distribución adaptable de los campos

  Widget _filaCampos(
      Widget primero,
      Widget segundo,
      ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 550) {
          return Column(
            children: [
              primero,
              const SizedBox(height: 16),
              segundo,
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: primero),
            const SizedBox(width: 16),
            Expanded(child: segundo),
          ],
        );
      },
    );
  }

  // ==========================================
  // SECCIÓN DE FOTOGRAFÍA
  // ==========================================

  Widget _seccionFotografia() {
    return Column(
      children: [
        Container(
          width: 135,
          height: 135,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFFE3EDF9),
            border: Border.all(
              color: azul,
              width: 3,
            ),
          ),
          child: ClipOval(
            child: _imagenBytes != null
                ? Image.memory(
              _imagenBytes!,
              fit: BoxFit.cover,
              width: 135,
              height: 135,
              errorBuilder: (_, _, _) {
                return const Icon(
                  Icons.broken_image_outlined,
                  color: azul,
                  size: 60,
                );
              },
            )
                : const Icon(
              Icons.person,
              size: 85,
              color: azul,
            ),
          ),
        ),

        const SizedBox(height: 12),

        const Text(
          'Fotografía de perfil',
          style: TextStyle(
            color: azul,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 5),

        const Text(
          'Captura o selecciona una imagen.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.blueGrey,
          ),
        ),

        const SizedBox(height: 18),

        Wrap(
          alignment: WrapAlignment.center,
          spacing: 12,
          runSpacing: 12,
          children: [
            ElevatedButton.icon(
              onPressed: _guardando || _procesandoFoto
                  ? null
                  : _tomarFotografia,
              icon: const Icon(Icons.camera_alt),
              label: const Text('Tomar fotografía'),
              style: ElevatedButton.styleFrom(
                backgroundColor: azul,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.all(16),
              ),
            ),

            OutlinedButton.icon(
              onPressed: _guardando || _procesandoFoto
                  ? null
                  : _cargarFotografia,
              icon: const Icon(Icons.upload_file),
              label: const Text('Cargar fotografía'),
              style: OutlinedButton.styleFrom(
                foregroundColor: azul,
                padding: const EdgeInsets.all(16),
                side: const BorderSide(color: azul),
              ),
            ),
          ],
        ),

        if (_procesandoFoto) ...[
          const SizedBox(height: 12),
          const CircularProgressIndicator(color: azul),
        ],

        if (_fotografia != null) ...[
          const SizedBox(height: 8),

          TextButton.icon(
            onPressed: _guardando || _procesandoFoto
                ? null
                : _quitarFotografia,
            icon: const Icon(
              Icons.delete_outline,
              color: Colors.red,
            ),
            label: const Text(
              'Quitar fotografía',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],

        const SizedBox(height: 8),

        const Text(
          'JPG, JPEG, PNG o WEBP. Máximo 5 MB.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            color: Colors.blueGrey,
          ),
        ),

        const SizedBox(height: 6),

        const Text(
          'Fotografía opcional. Para la demostración, '
              'utiliza una imagen ficticia.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            color: Colors.blueGrey,
          ),
        ),
      ],
    );
  }

  // ==========================================
  // INTERFAZ PRINCIPAL
  // ==========================================

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_guardando,
      child: Scaffold(
        backgroundColor: const Color(0xFFF1F5F9),

        appBar: AppBar(
          backgroundColor: azul,
          foregroundColor: Colors.white,
          title: const Text(
            'SIGCE | Registro de alumnos',
            style: TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),
        ),

        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),

            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 850,
                ),

                child: Card(
                  color: Colors.white,
                  elevation: 3,

                  child: Padding(
                    padding: const EdgeInsets.all(28),

                    child: Form(
                      key: _formKey,

                      child: Column(
                        crossAxisAlignment:
                        CrossAxisAlignment.stretch,

                        children: [

                          // ENCABEZADO

                          const Icon(
                            Icons.school_rounded,
                            size: 85,
                            color: azul,
                          ),

                          const SizedBox(height: 10),

                          const Text(
                            'Registro de nuevo alumno',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: azul,
                            ),
                          ),

                          const SizedBox(height: 8),

                          const Text(
                            'Completa tu información para '
                                'crear una cuenta en SIGCE.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.blueGrey,
                              fontSize: 15,
                            ),
                          ),

                          const SizedBox(height: 28),

                          // FOTOGRAFÍA

                          _seccionFotografia(),

                          const SizedBox(height: 28),

                          // DATOS PERSONALES

                          _tituloSeccion(
                            'Datos personales',
                            Icons.person_outline,
                          ),

                          const Divider(),
                          const SizedBox(height: 15),

                          _filaCampos(
                            _campo(
                              controller: _nombreController,
                              etiqueta: 'Nombre(s)',
                              icono: Icons.person_outline,
                              validator: _obligatorio,
                            ),

                            _campo(
                              controller: _apellidosController,
                              etiqueta: 'Apellidos',
                              icono: Icons.person_outline,
                              validator: _obligatorio,
                            ),
                          ),

                          const SizedBox(height: 16),

                          _campo(
                            controller: _telefonoController,
                            etiqueta: 'Teléfono (opcional)',
                            icono: Icons.phone_outlined,
                            teclado: TextInputType.phone,
                            validator: (valor) {
                              final telefono =
                                  valor?.trim() ?? '';

                              if (telefono.isNotEmpty &&
                                  !RegExp(r'^[0-9]{10}$')
                                      .hasMatch(telefono)) {
                                return 'Ingresa 10 dígitos';
                              }

                              return null;
                            },
                          ),

                          const SizedBox(height: 28),

                          // DATOS ACADÉMICOS

                          _tituloSeccion(
                            'Datos académicos',
                            Icons.school_outlined,
                          ),

                          const Divider(),
                          const SizedBox(height: 15),

                          if (_cargandoCatalogo)
                            const LinearProgressIndicator(
                              color: azul,
                            )
                          else ...[
                            DropdownButtonFormField<int>(
                              key: const ValueKey('carrera'),
                              initialValue: _carreraId,
                              isExpanded: true,

                              decoration: _decoracion(
                                'Selecciona tu carrera',
                                Icons.menu_book,
                              ),

                              items: _carreras.map((carrera) {
                                return DropdownMenuItem<int>(
                                  value:
                                  (carrera['id'] as num)
                                      .toInt(),
                                  child: Text(
                                    carrera['nombre'].toString(),
                                    overflow:
                                    TextOverflow.ellipsis,
                                  ),
                                );
                              }).toList(),

                              onChanged: _guardando
                                  ? null
                                  : _seleccionarCarrera,

                              validator: (valor) {
                                return valor == null
                                    ? 'Selecciona una carrera'
                                    : null;
                              },
                            ),

                            if (_carreras.isEmpty)
                              TextButton(
                                onPressed: _guardando
                                    ? null
                                    : _cargarCarreras,
                                child: const Text(
                                  'Volver a cargar carreras',
                                ),
                              ),

                            const SizedBox(height: 16),

                            if (_cargandoGrupos)
                              const LinearProgressIndicator(
                                color: azul,
                              )
                            else
                              _filaCampos(

                                // SEMESTRE

                                DropdownButtonFormField<int>(
                                  key: ValueKey(
                                    'semestre_$_carreraId',
                                  ),

                                  initialValue: _semestre,
                                  isExpanded: true,

                                  decoration: _decoracion(
                                    'Semestre',
                                    Icons.calendar_month,
                                  ),

                                  items: _semestres.map((s) {
                                    return DropdownMenuItem<int>(
                                      value: s,
                                      child: Text(
                                        'Semestre $s',
                                      ),
                                    );
                                  }).toList(),

                                  onChanged: _guardando ||
                                      _carreraId == null
                                      ? null
                                      : _seleccionarSemestre,

                                  validator: (valor) {
                                    return valor == null
                                        ? 'Selecciona un semestre'
                                        : null;
                                  },
                                ),

                                // GRUPO

                                DropdownButtonFormField<int>(
                                  key: ValueKey(
                                    'grupo_${_carreraId}_$_semestre',
                                  ),

                                  initialValue: _grupoId,
                                  isExpanded: true,

                                  decoration: _decoracion(
                                    'Grupo',
                                    Icons.groups,
                                  ),

                                  items: _gruposFiltrados
                                      .map((grupo) {
                                    return DropdownMenuItem<int>(
                                      value:
                                      (grupo['id'] as num)
                                          .toInt(),
                                      child: Text(
                                        '${grupo['nombre']} - '
                                            '${grupo['turno']}',
                                        overflow:
                                        TextOverflow.ellipsis,
                                      ),
                                    );
                                  }).toList(),

                                  onChanged: _guardando ||
                                      _semestre == null
                                      ? null
                                      : (valor) {
                                    setState(() {
                                      _grupoId = valor;
                                    });
                                  },

                                  validator: (valor) {
                                    return valor == null
                                        ? 'Selecciona un grupo'
                                        : null;
                                  },
                                ),
                              ),
                          ],

                          const SizedBox(height: 16),

                          // INFORMACIÓN DE MATRÍCULA Y CORREO

                          Container(
                            padding: const EdgeInsets.all(14),

                            decoration: BoxDecoration(
                              color: const Color(0xFFE3EDF9),
                              borderRadius:
                              BorderRadius.circular(8),
                            ),

                            child: const Row(
                              children: [
                                Icon(
                                  Icons.info_outline,
                                  color: azul,
                                ),

                                SizedBox(width: 12),

                                Expanded(
                                  child: Text(
                                    'Tu matrícula y correo '
                                        'institucional se generarán '
                                        'automáticamente al guardar '
                                        'el registro.',
                                    style: TextStyle(
                                      color: azul,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 28),

                          // DATOS DE ACCESO

                          _tituloSeccion(
                            'Datos de acceso',
                            Icons.lock_outline,
                          ),

                          const Divider(),
                          const SizedBox(height: 15),

                          _filaCampos(

                            // CONTRASEÑA

                            TextFormField(
                              controller: _passwordController,
                              enabled: !_guardando,
                              obscureText: _ocultarPassword,

                              decoration: _decoracion(
                                'Contraseña',
                                Icons.lock_outline,

                                iconoFinal: IconButton(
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
                                    valor.length < 8) {
                                  return 'Mínimo 8 caracteres';
                                }

                                if (valor.length > 72) {
                                  return 'Máximo 72 caracteres';
                                }

                                return null;
                              },
                            ),

                            // CONFIRMAR CONTRASEÑA

                            TextFormField(
                              controller: _confirmarController,
                              enabled: !_guardando,
                              obscureText: _ocultarConfirmacion,

                              decoration: _decoracion(
                                'Confirmar contraseña',
                                Icons.lock_outline,

                                iconoFinal: IconButton(
                                  icon: Icon(
                                    _ocultarConfirmacion
                                        ? Icons.visibility_off
                                        : Icons.visibility,
                                  ),

                                  onPressed: () {
                                    setState(() {
                                      _ocultarConfirmacion =
                                      !_ocultarConfirmacion;
                                    });
                                  },
                                ),
                              ),

                              validator: (valor) {
                                if (valor == null ||
                                    valor.isEmpty) {
                                  return 'Confirma tu contraseña';
                                }

                                if (valor !=
                                    _passwordController.text) {
                                  return 'Las contraseñas no coinciden';
                                }

                                return null;
                              },
                            ),
                          ),

                          // MENSAJES DE ERROR

                          if (_mensajeError != null) ...[
                            const SizedBox(height: 20),

                            Container(
                              padding: const EdgeInsets.all(14),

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

                                  const SizedBox(width: 10),

                                  Expanded(
                                    child: Text(
                                      _mensajeError!,
                                      style: const TextStyle(
                                        color: Colors.red,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],

                          const SizedBox(height: 28),

                          // BOTÓN GUARDAR REGISTRO

                          SizedBox(
                            height: 52,

                            child: ElevatedButton.icon(
                              onPressed: _guardando ||
                                  _cargandoCatalogo ||
                                  _cargandoGrupos ||
                                  _procesandoFoto
                                  ? null
                                  : _registrarAlumno,

                              style: ElevatedButton.styleFrom(
                                backgroundColor: azul,
                                foregroundColor: Colors.white,

                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                  BorderRadius.circular(8),
                                ),
                              ),

                              icon: _guardando
                                  ? const SizedBox(
                                width: 20,
                                height: 20,
                                child:
                                CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                                  : const Icon(Icons.save),

                              label: Text(
                                _guardando
                                    ? 'Guardando registro...'
                                    : 'Guardar registro',

                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 12),

                          // REGRESAR AL LOGIN

                          TextButton.icon(
                            onPressed: _guardando
                                ? null
                                : () => Navigator.pop(context),

                            icon: const Icon(Icons.arrow_back),

                            label: const Text(
                              'Regresar al inicio de sesión',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),

        // PIE DE PÁGINA

        bottomNavigationBar: Container(
          color: azul,
          padding: const EdgeInsets.all(12),

          child: const Text(
            'SIGCE © 2026 | Sistema Integral de Gestión '
                'y Control Escolar',

            textAlign: TextAlign.center,

            style: TextStyle(
              color: Colors.white,
              fontSize: 12,
            ),
          ),
        ),
      ),
    );
  }
}
