import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/admin_service.dart';
import 'login_screen.dart';
import 'credencial_screen.dart';
import 'docente_admin_screen.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  final AdminService _service = AdminService();

  final TextEditingController _buscarController =
  TextEditingController();

  final ScrollController _horizontalController =
  ScrollController();

  static const Color azul = Color(0xFF153C70);
  static const Color fondo = Color(0xFFF1F5F9);

  int _seccion = 0;
  int _revisionCredenciales = 0;
  int _revisionDocentes = 0;
  bool _cargando = true;
  bool _ocupado = false;
  String? _error;

  int? _alumnoSeleccionado;
  int? _fCarrera;
  int? _fSemestre;
  int? _fGrupo;

  String _fEstado = 'Todos';

  Map<String, int> _estadisticas = {};
  List<Map<String, dynamic>> _registros = [];

  final List<String> _titulos = [
    'Inicio',
    'Alumnos',
    'Docentes',
    'Credenciales',
    'Carreras',
    'Grupos',
  ];

  final List<IconData> _iconos = [
    Icons.dashboard,
    Icons.school,
    Icons.people,
    Icons.badge,
    Icons.menu_book,
    Icons.groups,
  ];

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  @override
  void dispose() {
    _buscarController.dispose();
    _horizontalController.dispose();
    super.dispose();
  }

  // ==========================================
  // FUNCIONES AUXILIARES
  // ==========================================

  Map<String, dynamic> _map(dynamic valor) {
    return valor is Map
        ? Map<String, dynamic>.from(valor)
        : {};
  }

  int? _id(dynamic valor) {
    return valor is num ? valor.toInt() : null;
  }

  String _txt(dynamic valor) {
    return valor?.toString() ?? '—';
  }

  String _estado(dynamic activo) {
    if (activo == null) return 'Sin información';
    return activo == true ? 'Activo' : 'Inactivo';
  }

  String _nombreCompleto(Map<String, dynamic> alumno) {
    final perfil = _map(alumno['perfiles']);

    return '${perfil['nombre'] ?? ''} '
        '${perfil['apellidos'] ?? ''}'.trim();
  }

  void _aviso(String mensaje, {bool error = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(mensaje),
        backgroundColor:
        error ? Colors.red.shade700 : Colors.green.shade700,
      ),
    );
  }

  // ==========================================
  // CARGAR INFORMACIÓN
  // ==========================================

  Future<void> _cargarDatos() async {
    if (!mounted) return;

    final seccionActual = _seccion;

    if (seccionActual == 2) {
      setState(() {
        _cargando = false;
        _error = null;
        _revisionDocentes++;
      });
      return;
    }

    if (seccionActual == 3) {
      setState(() {
        _cargando = false;
        _error = null;
        _revisionCredenciales++;
      });
      return;
    }

    setState(() {
      _cargando = true;
      _error = null;
    });

    try {
      Map<String, int> estadisticas = {};
      List<Map<String, dynamic>> registros = [];

      switch (seccionActual) {
        case 0:
          estadisticas =
          await _service.obtenerEstadisticas();
          break;

        case 1:
          registros = await _service.obtenerAlumnos();
          break;

        case 4:
          registros = await _service.obtenerCarreras();
          break;

        case 5:
          registros = await _service.obtenerGrupos();
          break;
      }

      if (!mounted || seccionActual != _seccion) return;

      setState(() {
        _estadisticas = estadisticas;
        _registros = registros;
        _cargando = false;

        if (!registros.any(
              (r) => _id(r['id']) == _alumnoSeleccionado,
        )) {
          _alumnoSeleccionado = null;
        }
      });
    } catch (e) {
      if (!mounted || seccionActual != _seccion) return;

      setState(() {
        _error =
        'No fue posible consultar la información.\n$e';

        _cargando = false;
      });
    }
  }

  // ==========================================
  // CAMBIAR SECCIÓN
  // ==========================================

  void _cambiarSeccion(int indice) {
    if (_ocupado || _cargando) return;

    setState(() {
      _seccion = indice;
      _buscarController.clear();
      _alumnoSeleccionado = null;

      _fCarrera = null;
      _fSemestre = null;
      _fGrupo = null;
      _fEstado = 'Todos';

      _registros = [];
    });

    _cargarDatos();
  }

  // ==========================================
  // CERRAR SESIÓN
  // ==========================================

  Future<void> _cerrarSesion() async {
    if (_ocupado) return;

    try {
      await Supabase.instance.client.auth.signOut();

      if (!mounted) return;

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => const LoginScreen(),
        ),
            (route) => false,
      );
    } catch (e) {
      _aviso(
        'No fue posible cerrar la sesión.',
        error: true,
      );
    }
  }

  // ==========================================
  // TARJETAS DE ESTADÍSTICAS
  // ==========================================

  Widget _tarjetaEstadistica(
      String titulo,
      String clave,
      IconData icono,
      Color color,
      ) {
    return Card(
      elevation: 2,
      child: Container(
        width: 240,
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icono, size: 36, color: color),

            const SizedBox(height: 15),

            Text(
              '${_estadisticas[clave] ?? 0}',
              style: const TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: azul,
              ),
            ),

            Text(
              titulo,
              style: const TextStyle(fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // PANEL DE INICIO
  // ==========================================

  Widget _inicio() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Panel administrativo',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: azul,
          ),
        ),

        const SizedBox(height: 8),

        const Text(
          'Bienvenido al Sistema Integral de Gestión '
              'y Control Escolar.',
          style: TextStyle(fontSize: 16),
        ),

        const SizedBox(height: 25),

        Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            _tarjetaEstadistica(
              'Alumnos registrados',
              'alumnos',
              Icons.school,
              Colors.blue,
            ),

            _tarjetaEstadistica(
              'Docentes registrados',
              'docentes',
              Icons.people,
              Colors.teal,
            ),

            _tarjetaEstadistica(
              'Credenciales',
              'credenciales',
              Icons.badge,
              Colors.indigo,
            ),

            _tarjetaEstadistica(
              'Asistencias',
              'asistencias',
              Icons.fact_check,
              Colors.orange,
            ),

            _tarjetaEstadistica(
              'Carreras',
              'carreras',
              Icons.menu_book,
              Colors.purple,
            ),

            _tarjetaEstadistica(
              'Grupos',
              'grupos',
              Icons.groups,
              Colors.cyan,
            ),
          ],
        ),

        const SizedBox(height: 30),

        const Text(
          'Accesos rápidos',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: azul,
          ),
        ),

        const SizedBox(height: 15),

        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            ElevatedButton.icon(
              onPressed: () => _cambiarSeccion(1),
              icon: const Icon(Icons.school),
              label: const Text('Consultar alumnos'),
            ),

            ElevatedButton.icon(
              onPressed: () => _cambiarSeccion(2),
              icon: const Icon(Icons.people),
              label: const Text('Consultar docentes'),
            ),

            ElevatedButton.icon(
              onPressed: () => _cambiarSeccion(3),
              icon: const Icon(Icons.badge),
              label: const Text('Consultar credenciales'),
            ),
          ],
        ),
      ],
    );
  }

  // ==========================================
  // TABLA GENERAL
  // ==========================================

  Widget _tabla(
      List<String> columnas,
      List<List<String>> filas,
      ) {
    return Card(
      elevation: 2,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor: WidgetStateProperty.all(
            const Color(0xFFE3EDF9),
          ),

          columns: columnas.map((columna) {
            return DataColumn(
              label: Text(
                columna,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: azul,
                ),
              ),
            );
          }).toList(),

          rows: filas.map((fila) {
            return DataRow(
              cells: fila.map((valor) {
                return DataCell(Text(valor));
              }).toList(),
            );
          }).toList(),
        ),
      ),
    );
  }

  // ==========================================
  // SELECTOR DE CATÁLOGOS
  // ==========================================

  Widget _selector(
      String etiqueta,
      int? valor,
      List<DropdownMenuItem<int>> opciones,
      ValueChanged<int?> cambio, {
        bool todos = true,
      }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),

      child: InputDecorator(
        decoration: InputDecoration(
          labelText: etiqueta,
          border: const OutlineInputBorder(),
          filled: true,
          fillColor: Colors.white,
        ),

        child: DropdownButtonHideUnderline(
          child: DropdownButton<int>(
            isExpanded: true,

            value: opciones.any(
                  (opcion) => opcion.value == valor,
            )
                ? valor
                : null,

            hint: Text(
              todos ? 'Todos' : 'Seleccionar',
            ),

            items: [
              if (todos)
                const DropdownMenuItem<int>(
                  value: null,
                  child: Text('Todos'),
                ),

              ...opciones,
            ],

            onChanged: cambio,
          ),
        ),
      ),
    );
  }

  // ==========================================
  // CONSULTAR ESTUDIANTE
  // ==========================================

  Future<void> _consultar(
      Map<String, dynamic> alumno,
      ) async {
    if (_ocupado) return;

    setState(() => _ocupado = true);

    try {
      final dato = await _service.obtenerAlumnoPorId(
        _id(alumno['id'])!,
      );

      final perfil = _map(dato['perfiles']);
      final grupo = _map(dato['grupos']);
      final carrera = _map(grupo['carreras']);

      String? foto;
      String? errorFoto;

      try {
        foto = await _service.obtenerUrlFotografia(
          perfil['foto_perfil']?.toString(),
        );
      } catch (e) {
        errorFoto = 'No fue posible cargar la fotografía.';
      }

      if (!mounted) return;

      final urlFoto = foto;
      final mensajeFoto = errorFoto;

      final datosPersonales = <String, dynamic>{
        'Matrícula': dato['matricula'],
        'Nombre(s)': perfil['nombre'],
        'Apellidos': perfil['apellidos'],
        'Correo institucional': perfil['correo'],
        'Teléfono': dato['telefono'],
        'Estado': _estado(perfil['activo']),
      };

      final datosAcademicos = <String, dynamic>{
        'Carrera': carrera['nombre'],
        'Semestre': grupo['semestre'],
        'Grupo': grupo['nombre'],
        'Turno': grupo['turno'],
        'Periodo': grupo['periodo'],
      };

      await showDialog<void>(
        context: context,

        builder: (ctx) => AlertDialog(
          title: const Text(
            'Información del estudiante',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: azul,
              fontWeight: FontWeight.bold,
            ),
          ),

          content: SizedBox(
            width: 550,

            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: urlFoto == null
                        ? const CircleAvatar(
                      radius: 60,
                      backgroundColor: Color(0xFFE3EDF9),
                      child: Icon(
                        Icons.person,
                        size: 65,
                        color: azul,
                      ),
                    )
                        : ClipOval(
                      child: Image.network(
                        urlFoto,
                        width: 120,
                        height: 120,
                        fit: BoxFit.cover,

                        errorBuilder:
                            (context, error, stack) {
                          return const CircleAvatar(
                            radius: 60,
                            child: Icon(
                              Icons.broken_image,
                              size: 55,
                            ),
                          );
                        },
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  Center(
                    child: Text(
                      _nombreCompleto(dato),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: azul,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  if (mensajeFoto != null)
                    Text(
                      mensajeFoto,
                      style: const TextStyle(
                        color: Colors.red,
                      ),
                    ),

                  const SizedBox(height: 20),

                  const Text(
                    'Datos personales',
                    style: TextStyle(
                      color: azul,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const Divider(),

                  for (final item in datosPersonales.entries)
                    _campoDetalle(
                      item.key,
                      _txt(item.value),
                    ),

                  const SizedBox(height: 20),

                  const Text(
                    'Datos académicos',
                    style: TextStyle(
                      color: azul,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const Divider(),

                  for (final item in datosAcademicos.entries)
                    _campoDetalle(
                      item.key,
                      _txt(item.value),
                    ),
                ],
              ),
            ),
          ),

          actions: [
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: azul,
              ),

              onPressed: () => Navigator.pop(ctx),

              child: const Text('Cerrar'),
            ),
          ],
        ),
      );
    } catch (e) {
      _aviso(
        'No fue posible consultar al estudiante: $e',
        error: true,
      );
    } finally {
      if (mounted) {
        setState(() => _ocupado = false);
      }
    }
  }

  Widget _campoDetalle(String etiqueta, String valor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Text(
            etiqueta,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: azul,
            ),
          ),

          const SizedBox(height: 4),

          SelectableText(valor),
        ],
      ),
    );
  }

  // ==========================================
  // EDITAR ESTUDIANTE
  // ==========================================

  Future<void> _editar(
      Map<String, dynamic> alumno,
      ) async {
    if (_ocupado) return;

    setState(() => _ocupado = true);

    try {
      final carreras =
      await _service.obtenerCarrerasActivas();

      final grupos = await _service.obtenerGrupos();

      if (!mounted) return;

      final perfil = _map(alumno['perfiles']);
      final grupoActual = _map(alumno['grupos']);

      String nombre =
          perfil['nombre']?.toString() ?? '';

      String apellidos =
          perfil['apellidos']?.toString() ?? '';

      String telefono =
          alumno['telefono']?.toString() ?? '';

      int? carrera = _id(grupoActual['carrera_id']);
      int? semestre = _id(grupoActual['semestre']);
      int? grupo = _id(alumno['grupo_id']);

      if (!carreras.any(
            (c) => _id(c['id']) == carrera,
      )) {
        carrera = null;
        semestre = null;
        grupo = null;
      }

      final formKey = GlobalKey<FormState>();

      final guardar = await showDialog<bool>(
        context: context,
        barrierDismissible: false,

        builder: (ctx) => StatefulBuilder(
          builder: (ctx, cambiar) {
            final gruposCarrera = grupos.where((g) {
              return _id(g['carrera_id']) == carrera;
            }).toList();

            final semestres = gruposCarrera
                .map((g) => _id(g['semestre']))
                .whereType<int>()
                .toSet()
                .toList()
              ..sort();

            final gruposSemestre =
            gruposCarrera.where((g) {
              return _id(g['semestre']) == semestre;
            }).toList();

            final grupoValido = grupo != null &&
                gruposSemestre.any(
                      (g) => _id(g['id']) == grupo,
                );

            return AlertDialog(
              title: const Text(
                'Editar estudiante',
                style: TextStyle(
                  color: azul,
                  fontWeight: FontWeight.bold,
                ),
              ),

              content: SizedBox(
                width: 550,

                child: SingleChildScrollView(
                  child: Form(
                    key: formKey,

                    child: Column(
                      crossAxisAlignment:
                      CrossAxisAlignment.stretch,

                      children: [
                        Container(
                          padding: const EdgeInsets.all(15),

                          decoration: BoxDecoration(
                            color: const Color(0xFFE3EDF9),
                            borderRadius:
                            BorderRadius.circular(10),
                          ),

                          child: Column(
                            crossAxisAlignment:
                            CrossAxisAlignment.start,

                            children: [
                              const Row(
                                children: [
                                  Icon(
                                    Icons.lock_outline,
                                    color: azul,
                                  ),

                                  SizedBox(width: 8),

                                  Text(
                                    'Datos protegidos',
                                    style: TextStyle(
                                      color: azul,
                                      fontWeight:
                                      FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 12),

                              Text(
                                'Matrícula: '
                                    '${_txt(alumno['matricula'])}',
                              ),

                              const SizedBox(height: 6),

                              Text(
                                'Correo: '
                                    '${_txt(perfil['correo'])}',
                              ),

                              const SizedBox(height: 8),

                              const Text(
                                'La matrícula y el correo '
                                    'no pueden modificarse.',
                                style: TextStyle(
                                  color: azul,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 20),

                        const Text(
                          'Datos personales',
                          style: TextStyle(
                            color: azul,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 15),

                        TextFormField(
                          initialValue: nombre,

                          decoration: const InputDecoration(
                            labelText: 'Nombre(s)',
                            prefixIcon:
                            Icon(Icons.person_outline),
                            border: OutlineInputBorder(),
                          ),

                          onChanged: (v) => nombre = v,

                          validator: (v) {
                            if ((v ?? '').trim().isEmpty) {
                              return 'Campo obligatorio';
                            }

                            return null;
                          },
                        ),

                        const SizedBox(height: 15),

                        TextFormField(
                          initialValue: apellidos,

                          decoration: const InputDecoration(
                            labelText: 'Apellidos',
                            prefixIcon:
                            Icon(Icons.person_outline),
                            border: OutlineInputBorder(),
                          ),

                          onChanged: (v) => apellidos = v,

                          validator: (v) {
                            if ((v ?? '').trim().isEmpty) {
                              return 'Campo obligatorio';
                            }

                            return null;
                          },
                        ),

                        const SizedBox(height: 15),

                        TextFormField(
                          initialValue: telefono,
                          keyboardType: TextInputType.phone,

                          decoration: const InputDecoration(
                            labelText: 'Teléfono',
                            prefixIcon:
                            Icon(Icons.phone_outlined),
                            border: OutlineInputBorder(),
                          ),

                          onChanged: (v) => telefono = v,

                          validator: (v) {
                            final valor = (v ?? '').trim();

                            if (valor.isNotEmpty &&
                                !RegExp(r'^[0-9]{10}$')
                                    .hasMatch(valor)) {
                              return 'Ingresa 10 dígitos';
                            }

                            return null;
                          },
                        ),

                        const SizedBox(height: 25),

                        const Text(
                          'Datos académicos',
                          style: TextStyle(
                            color: azul,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 12),

                        _selector(
                          'Carrera',
                          carrera,

                          carreras.map((c) {
                            return DropdownMenuItem<int>(
                              value: _id(c['id']),

                              child: Text(
                                _txt(c['nombre']),
                                overflow:
                                TextOverflow.ellipsis,
                              ),
                            );
                          }).toList(),

                              (valor) {
                            cambiar(() {
                              carrera = valor;
                              semestre = null;
                              grupo = null;
                            });
                          },

                          todos: false,
                        ),

                        _selector(
                          'Semestre',
                          semestre,

                          semestres.map((s) {
                            return DropdownMenuItem<int>(
                              value: s,
                              child: Text('Semestre $s'),
                            );
                          }).toList(),

                              (valor) {
                            cambiar(() {
                              semestre = valor;
                              grupo = null;
                            });
                          },

                          todos: false,
                        ),

                        _selector(
                          'Grupo',
                          grupo,

                          gruposSemestre.map((g) {
                            return DropdownMenuItem<int>(
                              value: _id(g['id']),

                              child: Text(
                                '${g['nombre']} - '
                                    '${g['turno']} - '
                                    '${g['periodo']}',
                                overflow:
                                TextOverflow.ellipsis,
                              ),
                            );
                          }).toList(),

                              (valor) {
                            cambiar(() {
                              grupo = valor;
                            });
                          },

                          todos: false,
                        ),

                        if (!grupoValido)
                          const Padding(
                            padding: EdgeInsets.only(top: 8),

                            child: Text(
                              'Selecciona una carrera, '
                                  'semestre y grupo válidos.',
                              style: TextStyle(
                                color: Colors.red,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),

              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(ctx, false);
                  },

                  child: const Text('Cancelar'),
                ),

                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: azul,
                  ),

                  onPressed: !grupoValido
                      ? null
                      : () {
                    if (formKey.currentState!
                        .validate()) {
                      Navigator.pop(ctx, true);
                    }
                  },

                  icon: const Icon(Icons.save),

                  label: const Text('Guardar cambios'),
                ),
              ],
            );
          },
        ),
      );

      if (guardar != true || !mounted) return;

      await _service.editarAlumno(
        alumnoId: _id(alumno['id'])!,
        nombre: nombre,
        apellidos: apellidos,
        telefono: telefono,
        grupoId: grupo!,
      );

      if (!mounted) return;

      _aviso('Estudiante actualizado correctamente.');

      if (_seccion == 1) {
        setState(() {
          _fCarrera = null;
          _fSemestre = null;
          _fGrupo = null;
          _buscarController.clear();
        });

        await _cargarDatos();
      }
    } catch (e) {
      _aviso(
        'No fue posible editar al estudiante: $e',
        error: true,
      );
    } finally {
      if (mounted) {
        setState(() => _ocupado = false);
      }
    }
  }

  // ==========================================
  // BAJA Y REACTIVACIÓN
  // ==========================================

  Future<void> _cambiarEstado(
      Map<String, dynamic> alumno,
      ) async {
    if (_ocupado) return;

    final perfil = _map(alumno['perfiles']);

    if (perfil['activo'] == null) return;

    final activo = perfil['activo'] == true;
    final nombre = _nombreCompleto(alumno);

    setState(() => _ocupado = true);

    try {
      final confirmar = await showDialog<bool>(
        context: context,
        barrierDismissible: false,

        builder: (ctx) => AlertDialog(
          icon: Icon(
            activo
                ? Icons.warning_amber_rounded
                : Icons.person_add,
            color: activo ? Colors.red : Colors.green,
            size: 55,
          ),

          title: Text(
            activo
                ? 'Dar de baja estudiante'
                : 'Reactivar estudiante',
            textAlign: TextAlign.center,
          ),

          content: Text(
            activo
                ? '¿Estás seguro de dar de baja a '
                '$nombre?\n\n'
                'Matrícula: ${alumno['matricula']}\n\n'
                'Se desactivará su perfil y su '
                'credencial, conservando su '
                'historial académico.'
                : '¿Deseas reactivar a $nombre?\n\n'
                'Matrícula: ${alumno['matricula']}\n\n'
                'La credencial deberá revalidarse '
                'por separado.',
          ),

          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(ctx, false);
              },

              child: const Text('Cancelar'),
            ),

            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor:
                activo ? Colors.red : Colors.green,
              ),

              onPressed: () {
                Navigator.pop(ctx, true);
              },

              child: Text(
                activo ? 'Dar de baja' : 'Reactivar',
              ),
            ),
          ],
        ),
      );

      if (confirmar != true || !mounted) return;

      if (activo) {
        await _service.eliminarAlumno(
          _id(alumno['id'])!,
        );

        _aviso(
          'Estudiante dado de baja correctamente.',
        );
      } else {
        await _service.reactivarAlumno(
          _id(alumno['id'])!,
        );

        _aviso(
          'Estudiante reactivado correctamente.',
        );
      }

      if (mounted && _seccion == 1) {
        setState(() {
          _fEstado = 'Todos';
        });

        await _cargarDatos();
      }
    } catch (e) {
      _aviso(
        'No fue posible cambiar el estado: $e',
        error: true,
      );
    } finally {
      if (mounted) {
        setState(() => _ocupado = false);
      }
    }
  }


  // ==========================================
  // ELIMINAR ESTUDIANTE DEFINITIVAMENTE
  // ==========================================

  Future<void> _eliminarDefinitivamente(
      Map<String, dynamic> alumno,
      ) async {
    if (_ocupado) return;

    final perfil = _map(alumno['perfiles']);
    final alumnoId = _id(alumno['id']);
    final matricula = _txt(alumno['matricula']);
    final nombre = _nombreCompleto(alumno);

    if (alumnoId == null) return;

    if (perfil['activo'] != false) {
      _aviso(
        'Primero debes dar de baja al estudiante.',
        error: true,
      );
      return;
    }

    setState(() => _ocupado = true);

    try {
      // Validar las condiciones antes de confirmar.

      await _service.validarEliminacionAlumno(alumnoId);

      if (!mounted) return;

      String confirmacion = '';

      final confirmar = await showDialog<bool>(
        context: context,
        barrierDismissible: false,

        builder: (ctx) => StatefulBuilder(
          builder: (ctx, cambiar) {
            return AlertDialog(
              icon: const Icon(
                Icons.warning_amber_rounded,
                color: Colors.red,
                size: 55,
              ),

              title: const Text(
                'Eliminar definitivamente',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),

              content: SizedBox(
                width: 450,

                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,

                    mainAxisSize: MainAxisSize.min,

                    children: [
                      Text('Estudiante: $nombre'),

                      const SizedBox(height: 8),

                      Text('Matrícula: $matricula'),

                      const SizedBox(height: 20),

                      const Text(
                        'Esta operación eliminará permanentemente:',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 10),

                      const Text(
                        '• Registro académico\n'
                            '• Información personal\n'
                            '• Fotografía de perfil\n'
                            '• Credencial digital\n'
                            '• Cuenta de autenticación',
                      ),

                      const SizedBox(height: 20),

                      const Text(
                        'Esta acción no se puede deshacer.',
                        style: TextStyle(
                          color: Colors.red,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 20),

                      Text(
                        'Escribe la matrícula $matricula '
                            'para confirmar la eliminación.',
                      ),

                      const SizedBox(height: 10),

                      TextField(
                        decoration: const InputDecoration(
                          labelText: 'Confirmar matrícula',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.lock_outline),
                        ),

                        onChanged: (valor) {
                          cambiar(() {
                            confirmacion = valor.trim();
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ),

              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(ctx, false);
                  },

                  child: const Text('Cancelar'),
                ),

                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor:
                    Colors.red.shade900,
                    foregroundColor: Colors.white,
                  ),

                  onPressed: confirmacion == matricula
                      ? () {
                    Navigator.pop(ctx, true);
                  }
                      : null,

                  icon: const Icon(Icons.delete_forever),

                  label: const Text(
                    'Eliminar definitivamente',
                  ),
                ),
              ],
            );
          },
        ),
      );

      if (confirmar != true || !mounted) return;

      await _service.eliminarAlumnoDefinitivamente(
        alumnoId,
      );

      if (!mounted) return;

      setState(() {
        _alumnoSeleccionado = null;
        _fCarrera = null;
        _fSemestre = null;
        _fGrupo = null;
        _fEstado = 'Todos';
        _buscarController.clear();
      });

      await _cargarDatos();

      _aviso(
        'Estudiante eliminado definitivamente.',
      );

    } catch (e) {
      _aviso(
        'No fue posible eliminar al estudiante: $e',
        error: true,
      );
    } finally {
      if (mounted) {
        setState(() => _ocupado = false);
      }
    }
  }



  // ==========================================
  // BOTONES ADMINISTRATIVOS
  // ==========================================

  Widget _botonAccion(
      String texto,
      IconData icono,
      Color color,
      VoidCallback? accion,
      ) {
    return ElevatedButton.icon(
      onPressed: accion,

      icon: Icon(icono, size: 20),

      label: Text(texto),

      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,

        disabledBackgroundColor:
        Colors.grey.shade200,

        disabledForegroundColor:
        Colors.grey.shade500,

        padding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 16,
        ),

        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }

  Widget _acciones(
      Map<String, dynamic>? seleccionado,
      ) {
    final perfil = _map(seleccionado?['perfiles']);

    final activo = perfil['activo'] == true;
    final inactivo = perfil['activo'] == false;

    final habilitado =
        seleccionado != null && !_ocupado;

    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: Colors.white,

        border: Border.all(
          color: const Color(0xFFD5DFEB),
        ),

        borderRadius: BorderRadius.circular(10),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          const Text(
            'Acciones administrativas',
            style: TextStyle(
              color: azul,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 8),

          if (seleccionado == null)
            const Row(
              children: [
                Icon(
                  Icons.info_outline,
                  color: Colors.grey,
                  size: 20,
                ),

                SizedBox(width: 8),

                Expanded(
                  child: Text(
                    'Selecciona un estudiante de la tabla '
                        'para habilitar las acciones.',
                  ),
                ),
              ],
            )
          else
            Container(
              width: double.infinity,

              padding: const EdgeInsets.all(12),

              decoration: BoxDecoration(
                color: const Color(0xFFE3EDF9),
                borderRadius: BorderRadius.circular(8),
              ),

              child: Row(
                children: [
                  const Icon(
                    Icons.check_circle,
                    color: azul,
                  ),

                  const SizedBox(width: 10),

                  Expanded(
                    child: Text(
                      'Estudiante seleccionado: '
                          '${_nombreCompleto(seleccionado)}'
                          ' | Matrícula: '
                          '${seleccionado['matricula']}',
                      style: const TextStyle(
                        color: azul,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  IconButton(
                    tooltip: 'Quitar selección',

                    onPressed: _ocupado
                        ? null
                        : () {
                      setState(() {
                        _alumnoSeleccionado = null;
                      });
                    },

                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),

          const SizedBox(height: 15),

          Wrap(
            spacing: 12,
            runSpacing: 10,

            children: [
              _botonAccion(
                'Consultar',
                Icons.visibility,
                azul,
                habilitado
                    ? () => _consultar(seleccionado)
                    : null,
              ),

              _botonAccion(
                'Editar',
                Icons.edit,
                Colors.orange.shade800,
                habilitado
                    ? () => _editar(seleccionado)
                    : null,
              ),

              _botonAccion(
                'Dar de baja',
                Icons.person_remove,
                Colors.red.shade700,
                habilitado && activo
                    ? () => _cambiarEstado(seleccionado)
                    : null,
              ),


              _botonAccion(
                'Reactivar',
                Icons.person_add,
                Colors.green.shade700,
                habilitado && inactivo
                    ? () => _cambiarEstado(seleccionado)
                    : null,
              ),
              _botonAccion(
                'Eliminar',
                Icons.delete_forever,
                Colors.red.shade900,
                habilitado && inactivo
                    ? () => _eliminarDefinitivamente(seleccionado)
                    : null,
              ),
            ],
          ),

          if (_ocupado) ...[
            const SizedBox(height: 15),

            const LinearProgressIndicator(
              color: azul,
            ),
          ],
        ],
      ),
    );
  }

  // ==========================================
  // TABLA DE ALUMNOS CON SELECCIÓN
  // ==========================================

  Widget _tablaAlumnos(
      List<Map<String, dynamic>> alumnos,
      ) {
    if (alumnos.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(30),

          child: Column(
            children: [
              Icon(
                Icons.search_off,
                size: 55,
                color: Colors.grey,
              ),

              SizedBox(height: 12),

              Text('No se encontraron estudiantes.'),
            ],
          ),
        ),
      );
    }

    return Card(
      elevation: 2,
      clipBehavior: Clip.antiAlias,

      child: Scrollbar(
        controller: _horizontalController,

        thumbVisibility: true,
        trackVisibility: true,
        interactive: true,

        thickness: 13,
        radius: const Radius.circular(8),

        scrollbarOrientation:
        ScrollbarOrientation.bottom,

        child: SingleChildScrollView(
          controller: _horizontalController,
          scrollDirection: Axis.horizontal,
          primary: false,

          padding: const EdgeInsets.only(
            bottom: 20,
          ),

          child: DataTable(
            showCheckboxColumn: false,

            columnSpacing: 24,
            horizontalMargin: 16,

            headingRowHeight: 52,
            dataRowMinHeight: 54,
            dataRowMaxHeight: 64,

            headingRowColor:
            WidgetStateProperty.all(
              const Color(0xFFE3EDF9),
            ),

            columns: [
              'Seleccionar',
              'Matrícula',
              'Nombre',
              'Apellidos',
              'Correo',
              'Carrera',
              'Semestre',
              'Grupo',
              'Estado',
            ].map((titulo) {
              return DataColumn(
                label: Text(
                  titulo,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: azul,
                  ),
                ),
              );
            }).toList(),

            rows: alumnos.map((alumno) {
              final perfil = _map(alumno['perfiles']);
              final grupo = _map(alumno['grupos']);
              final carrera = _map(grupo['carreras']);

              final alumnoId = _id(alumno['id']);

              final seleccionado =
                  alumnoId != null &&
                      _alumnoSeleccionado == alumnoId;

              final activo = perfil['activo'] == true;

              void seleccionar(bool? valor) {
                if (_ocupado || alumnoId == null) return;

                setState(() {
                  _alumnoSeleccionado =
                  valor == true ? alumnoId : null;
                });
              }

              return DataRow(
                selected: seleccionado,

                color: WidgetStateProperty.resolveWith(
                      (estados) {
                    if (seleccionado) {
                      return const Color(0xFFD6E8FA);
                    }

                    if (estados.contains(
                      WidgetState.hovered,
                    )) {
                      return const Color(0xFFF0F6FC);
                    }

                    return null;
                  },
                ),

                onSelectChanged:
                _ocupado ? null : seleccionar,

                cells: [
                  DataCell(
                    Checkbox(
                      value: seleccionado,
                      activeColor: azul,

                      onChanged:
                      _ocupado ? null : seleccionar,
                    ),
                  ),

                  DataCell(
                    Text(
                      _txt(alumno['matricula']),

                      style: TextStyle(
                        color: azul,

                        fontWeight: seleccionado
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                  ),

                  DataCell(
                    Text(_txt(perfil['nombre'])),
                  ),

                  DataCell(
                    Text(_txt(perfil['apellidos'])),
                  ),

                  DataCell(
                    Text(_txt(perfil['correo'])),
                  ),

                  DataCell(
                    SizedBox(
                      width: 230,

                      child: Text(
                        _txt(carrera['nombre']),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),

                  DataCell(
                    Text(_txt(grupo['semestre'])),
                  ),

                  DataCell(
                    Text(_txt(grupo['nombre'])),
                  ),

                  DataCell(
                    Container(
                      padding:
                      const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),

                      decoration: BoxDecoration(
                        color: perfil['activo'] == null
                            ? Colors.grey.shade100
                            : activo
                            ? Colors.green.shade50
                            : Colors.red.shade50,

                        borderRadius:
                        BorderRadius.circular(20),
                      ),

                      child: Text(
                        _estado(perfil['activo']),

                        style: TextStyle(
                          color: perfil['activo'] == null
                              ? Colors.grey
                              : activo
                              ? Colors.green.shade700
                              : Colors.red.shade700,

                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  // ==========================================
  // ADMINISTRACIÓN DE ALUMNOS
  // ==========================================

  Widget _alumnos() {
    final texto =
    _buscarController.text.trim().toLowerCase();

    final carreras = <int, String>{};
    final grupos = <int, Map<String, dynamic>>{};

    for (final alumno in _registros) {
      final grupo = _map(alumno['grupos']);
      final carrera = _map(grupo['carreras']);

      final carreraId = _id(grupo['carrera_id']);
      final grupoId = _id(grupo['id']);

      if (carreraId != null) {
        carreras[carreraId] =
            _txt(carrera['nombre']);
      }

      if (grupoId != null) {
        grupos[grupoId] = grupo;
      }
    }

    final gruposCarrera =
    grupos.values.where((grupo) {
      return _fCarrera == null ||
          _id(grupo['carrera_id']) == _fCarrera;
    }).toList();

    final semestres = gruposCarrera
        .map((grupo) => _id(grupo['semestre']))
        .whereType<int>()
        .toSet()
        .toList()
      ..sort();

    final gruposSemestre =
    gruposCarrera.where((grupo) {
      return _fSemestre == null ||
          _id(grupo['semestre']) == _fSemestre;
    }).toList();

    // BÚSQUEDA Y FILTROS

    final alumnos = _registros.where((alumno) {
      final perfil = _map(alumno['perfiles']);
      final grupo = _map(alumno['grupos']);

      final nombre =
      _nombreCompleto(alumno).toLowerCase();

      final matricula =
      _txt(alumno['matricula']).toLowerCase();

      final coincideTexto =
          nombre.contains(texto) ||
              matricula.contains(texto);

      final coincideCarrera =
          _fCarrera == null ||
              _id(grupo['carrera_id']) == _fCarrera;

      final coincideSemestre =
          _fSemestre == null ||
              _id(grupo['semestre']) == _fSemestre;

      final coincideGrupo =
          _fGrupo == null ||
              _id(grupo['id']) == _fGrupo;

      final coincideEstado =
          _fEstado == 'Todos' ||
              (_fEstado == 'Activo'
                  ? perfil['activo'] == true
                  : perfil['activo'] == false);

      return coincideTexto &&
          coincideCarrera &&
          coincideSemestre &&
          coincideGrupo &&
          coincideEstado;
    }).toList();

    // IDENTIFICAR AL ESTUDIANTE SELECCIONADO

    Map<String, dynamic>? seleccionado;

    for (final alumno in alumnos) {
      if (_alumnoSeleccionado != null &&
          _id(alumno['id']) == _alumnoSeleccionado) {
        seleccionado = alumno;
        break;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        const Text(
          'Administración de alumnos',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.bold,
            color: azul,
          ),
        ),

        const SizedBox(height: 8),

        const Text(
          'Consulta, actualiza y administra '
              'la información de los estudiantes.',
        ),

        const SizedBox(height: 20),

        // BARRA DE BÚSQUEDA

        TextField(
          controller: _buscarController,
          enabled: !_ocupado,

          onChanged: (_) {
            setState(() {
              _alumnoSeleccionado = null;
            });
          },

          decoration: InputDecoration(
            hintText:
            'Buscar por matrícula, nombre o apellidos',

            prefixIcon: const Icon(
              Icons.search,
              color: azul,
            ),

            suffixIcon: IconButton(
              icon: const Icon(Icons.clear),

              onPressed: _ocupado
                  ? null
                  : () {
                setState(() {
                  _buscarController.clear();
                  _alumnoSeleccionado = null;
                });
              },
            ),

            filled: true,
            fillColor: Colors.white,

            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),

        const SizedBox(height: 15),

        // FILTROS ACADÉMICOS

        Wrap(
          spacing: 12,
          runSpacing: 8,

          crossAxisAlignment:
          WrapCrossAlignment.center,

          children: [
            SizedBox(
              width: 280,

              child: _selector(
                'Carrera',
                _fCarrera,

                carreras.entries.map((carrera) {
                  return DropdownMenuItem<int>(
                    value: carrera.key,

                    child: Text(
                      carrera.value,
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                }).toList(),

                    (valor) {
                  if (_ocupado) return;

                  setState(() {
                    _fCarrera = valor;
                    _fSemestre = null;
                    _fGrupo = null;
                    _alumnoSeleccionado = null;
                  });
                },
              ),
            ),

            SizedBox(
              width: 150,

              child: _selector(
                'Semestre',
                _fSemestre,

                semestres.map((semestre) {
                  return DropdownMenuItem<int>(
                    value: semestre,
                    child: Text('$semestre'),
                  );
                }).toList(),

                    (valor) {
                  if (_ocupado) return;

                  setState(() {
                    _fSemestre = valor;
                    _fGrupo = null;
                    _alumnoSeleccionado = null;
                  });
                },
              ),
            ),

            SizedBox(
              width: 230,

              child: _selector(
                'Grupo',
                _fGrupo,

                gruposSemestre.map((grupo) {
                  return DropdownMenuItem<int>(
                    value: _id(grupo['id']),

                    child: Text(
                      '${grupo['nombre']} - '
                          '${grupo['periodo']}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                }).toList(),

                    (valor) {
                  if (_ocupado) return;

                  setState(() {
                    _fGrupo = valor;
                    _alumnoSeleccionado = null;
                  });
                },
              ),
            ),

            SizedBox(
              width: 150,

              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Estado',
                  border: OutlineInputBorder(),
                  filled: true,
                  fillColor: Colors.white,
                ),

                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    isExpanded: true,
                    value: _fEstado,

                    items: [
                      'Todos',
                      'Activo',
                      'Inactivo',
                    ].map((estado) {
                      return DropdownMenuItem<String>(
                        value: estado,
                        child: Text(estado),
                      );
                    }).toList(),

                    onChanged: _ocupado
                        ? null
                        : (valor) {
                      setState(() {
                        _fEstado =
                            valor ?? 'Todos';

                        _alumnoSeleccionado = null;
                      });
                    },
                  ),
                ),
              ),
            ),

            TextButton.icon(
              onPressed: _ocupado
                  ? null
                  : () {
                setState(() {
                  _fCarrera = null;
                  _fSemestre = null;
                  _fGrupo = null;
                  _fEstado = 'Todos';
                  _alumnoSeleccionado = null;

                  _buscarController.clear();
                });
              },

              icon: const Icon(Icons.filter_alt_off),

              label: const Text('Limpiar filtros'),
            ),
          ],
        ),

        const SizedBox(height: 20),

        // ACCIONES VISIBLES ENCIMA DE LA TABLA

        _acciones(seleccionado),

        const SizedBox(height: 20),

        // CONTADOR

        Text(
          'Total de alumnos encontrados: '
              '${alumnos.length}',

          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: azul,
          ),
        ),

        const SizedBox(height: 8),

        const Text(
          'Selecciona una fila o marca su casilla. '
              'Utiliza la barra inferior para desplazarte '
              'horizontalmente.',
          style: TextStyle(
            color: Colors.grey,
            fontSize: 13,
          ),
        ),

        const SizedBox(height: 12),

        // TABLA CON BARRA HORIZONTAL

        _tablaAlumnos(alumnos),
      ],
    );
  }

  // ==========================================
  // CONSULTAR CARRERAS
  // ==========================================

  Widget _carreras() {
    return _tabla(
      [
        'ID',
        'Clave',
        'Nombre',
        'Estado',
      ],

      _registros.map((carrera) {
        return [
          _txt(carrera['id']),
          _txt(carrera['clave']),
          _txt(carrera['nombre']),

          carrera['activo'] == true
              ? 'Activa'
              : 'Inactiva',
        ];
      }).toList(),
    );
  }

  // ==========================================
  // CONSULTAR GRUPOS
  // ==========================================

  Widget _grupos() {
    return _tabla(
      [
        'ID',
        'Grupo',
        'Carrera',
        'Semestre',
        'Turno',
        'Periodo',
      ],

      _registros.map((grupo) {
        final carrera = _map(grupo['carreras']);

        return [
          _txt(grupo['id']),
          _txt(grupo['nombre']),
          _txt(carrera['nombre']),
          _txt(grupo['semestre']),
          _txt(grupo['turno']),
          _txt(grupo['periodo']),
        ];
      }).toList(),
    );
  }

  // ==========================================
  // CONTENIDO PRINCIPAL
  // ==========================================

  Widget _contenido() {
    if (_seccion == 2) {
      return DocenteAdminScreen(
        key: ValueKey(_revisionDocentes),
      );
    }

    if (_seccion == 3) {
      return CredencialScreen(
        key: ValueKey(_revisionCredenciales),
      );
    }

    if (_cargando) {
      return const Center(
        child: CircularProgressIndicator(
          color: azul,
        ),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),

          child: Column(
            mainAxisSize: MainAxisSize.min,

            children: [
              const Icon(
                Icons.error_outline,
                color: Colors.red,
                size: 45,
              ),

              const SizedBox(height: 15),

              Text(
                _error!,
                textAlign: TextAlign.center,

                style: const TextStyle(
                  color: Colors.red,
                ),
              ),

              const SizedBox(height: 15),

              ElevatedButton.icon(
                onPressed: _cargarDatos,
                icon: const Icon(Icons.refresh),
                label: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
    }

    Widget contenido;

    switch (_seccion) {
      case 1:
        contenido = _alumnos();
        break;

      case 4:
        contenido = _carreras();
        break;

      case 5:
        contenido = _grupos();
        break;

      default:
        contenido = _inicio();
    }

    return SingleChildScrollView(
      key: ValueKey(_seccion),

      padding: const EdgeInsets.all(25),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          if (_seccion > 1) ...[
            Text(
              _titulos[_seccion],

              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: azul,
              ),
            ),

            const SizedBox(height: 15),

            Text(
              'Total de registros: ${_registros.length}',
            ),

            const SizedBox(height: 15),
          ],

          contenido,
        ],
      ),
    );
  }

  // ==========================================
  // MENÚ LATERAL
  // ==========================================

  Widget _menu({
    bool cerrarDrawer = false,
  }) {
    return Container(
      width: 240,
      color: azul,

      child: Column(
        children: [
          const SizedBox(height: 25),

          const CircleAvatar(
            radius: 35,
            backgroundColor: Colors.white,

            child: Icon(
              Icons.admin_panel_settings,
              size: 45,
              color: azul,
            ),
          ),

          const SizedBox(height: 12),

          const Text(
            'Administrador',

            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),

          const SizedBox(height: 25),

          Expanded(
            child: ListView.builder(
              itemCount: _titulos.length,

              itemBuilder: (context, indice) {
                return ListTile(
                  selected: _seccion == indice,

                  selectedTileColor: Colors.white24,
                  selectedColor: Colors.white,

                  iconColor: Colors.white,
                  textColor: Colors.white,

                  leading: Icon(_iconos[indice]),

                  title: Text(_titulos[indice]),

                  onTap: _ocupado || _cargando
                      ? null
                      : () {
                    if (cerrarDrawer) {
                      Navigator.pop(context);
                    }

                    _cambiarSeccion(indice);
                  },
                );
              },
            ),
          ),

          const Divider(color: Colors.white38),

          ListTile(
            leading: const Icon(
              Icons.logout,
              color: Colors.white,
            ),

            title: const Text(
              'Cerrar sesión',

              style: TextStyle(
                color: Colors.white,
              ),
            ),

            onTap: _ocupado ? null : _cerrarSesion,
          ),

          const SizedBox(height: 15),
        ],
      ),
    );
  }

  // ==========================================
  // INTERFAZ PRINCIPAL
  // ==========================================

  @override
  Widget build(BuildContext context) {
    final pantallaAmplia =
        MediaQuery.of(context).size.width >= 900;

    return Scaffold(
      backgroundColor: fondo,

      appBar: AppBar(
        backgroundColor: azul,
        foregroundColor: Colors.white,

        title: const Text(
          'SIGCE | Administración',

          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),

        actions: [
          IconButton(
            tooltip: 'Actualizar información',

            onPressed: _ocupado || _cargando
                ? null
                : _cargarDatos,

            icon: const Icon(Icons.refresh),
          ),

          IconButton(
            tooltip: 'Cerrar sesión',

            onPressed:
            _ocupado ? null : _cerrarSesion,

            icon: const Icon(Icons.logout),
          ),

          const SizedBox(width: 10),
        ],
      ),

      drawer: pantallaAmplia
          ? null
          : Drawer(
        child: _menu(cerrarDrawer: true),
      ),

      body: Row(
        children: [
          if (pantallaAmplia)
            _menu(),

          Expanded(
            child: _contenido(),
          ),
        ],
      ),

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
    );
  }
}
