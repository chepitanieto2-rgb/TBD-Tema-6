
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/docente_admin_service.dart';

class DocenteAdminScreen extends StatefulWidget {
  const DocenteAdminScreen({super.key});

  @override
  State<DocenteAdminScreen> createState() =>
      _DocenteAdminScreenState();
}

class _DocenteAdminScreenState
    extends State<DocenteAdminScreen> {
  static const Color azul = Color(0xFF153C70);
  static const Color fondo = Color(0xFFF1F5F9);

  final DocenteAdminService _service =
  DocenteAdminService();

  final TextEditingController _buscarController =
  TextEditingController();

  List<Map<String, dynamic>> _docentes = [];

  bool _cargando = true;
  bool _ocupado = false;

  String _error = '';
  String _busqueda = '';
  String _estado = 'Todos';

  @override
  void initState() {
    super.initState();
    _cargarDocentes();
  }

  @override
  void dispose() {
    _buscarController.dispose();
    super.dispose();
  }

  // ==========================================
  // CONSULTAR DOCENTES
  // ==========================================

  Future<void> _cargarDocentes() async {
    if (!mounted) return;

    setState(() {
      _cargando = true;
      _error = '';
    });

    try {
      final datos = await _service.obtenerDocentes();

      if (!mounted) return;

      setState(() {
        _docentes = datos;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error =
        'No fue posible consultar los docentes: $e';
      });
    } finally {
      if (mounted) {
        setState(() => _cargando = false);
      }
    }
  }

  Map<String, dynamic> _perfil(
      Map<String, dynamic> docente,
      ) {
    final perfil = docente['perfiles'];

    return perfil is Map
        ? Map<String, dynamic>.from(perfil)
        : {};
  }

  String _nombreCompleto(
      Map<String, dynamic> docente,
      ) {
    final perfil = _perfil(docente);

    return '${perfil['nombre'] ?? ''} '
        '${perfil['apellidos'] ?? ''}'
        .trim();
  }

  bool _activo(Map<String, dynamic> docente) {
    return _perfil(docente)['activo'] == true;
  }

  String _texto(dynamic valor) {
    if (valor == null ||
        valor.toString().trim().isEmpty) {
      return '—';
    }

    return valor.toString();
  }

  // ==========================================
  // FILTROS DE BÚSQUEDA
  // ==========================================

  List<Map<String, dynamic>> get _filtrados {
    final texto = _busqueda.trim().toLowerCase();

    return _docentes.where((docente) {
      final perfil = _perfil(docente);

      final contenido = [
        _nombreCompleto(docente),
        perfil['correo'] ?? '',
        docente['numero_empleado'] ?? '',
        docente['especialidad'] ?? '',
      ].join(' ').toLowerCase();

      final coincideBusqueda =
      contenido.contains(texto);

      final coincideEstado =
          _estado == 'Todos' ||
              (_estado == 'Activos' && _activo(docente)) ||
              (_estado == 'Inactivos' && !_activo(docente));

      return coincideBusqueda && coincideEstado;
    }).toList();
  }

  void _aviso(String mensaje, {bool error = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(mensaje),
        backgroundColor:
        error ? Colors.red.shade700 : Colors.green.shade700,
      ),
    );
  }

  // ==========================================
  // POST - REGISTRAR DOCENTE
  // ==========================================

  Future<void> _registrarDocente() async {
    if (_ocupado) return;

    setState(() => _ocupado = true);

    try {
      final resultado =
      await showDialog<Map<String, dynamic>>(
        context: context,
        barrierDismissible: false,
        builder: (context) {
          return _FormularioDocente(
            service: _service,
          );
        },
      );

      if (!mounted) return;

      if (resultado != null) {
        _buscarController.clear();

        setState(() {
          _busqueda = '';
          _estado = 'Todos';
        });

        await _cargarDocentes();

        if (!mounted) return;

        _aviso(
          resultado['mensaje']?.toString() ??
              'Docente registrado correctamente.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _ocupado = false);
      }
    }
  }

  // ==========================================
  // TARJETAS DE ESTADÍSTICAS
  // ==========================================

  Widget _tarjeta(
      String titulo,
      int cantidad,
      IconData icono,
      Color color,
      ) {
    return Container(
      width: 210,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFD5DFEB),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icono, color: color, size: 30),
          const SizedBox(height: 12),
          Text(
            '$cantidad',
            style: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            titulo,
            style: const TextStyle(
              color: Color(0xFF475569),
            ),
          ),
        ],
      ),
    );
  }

  Widget _estadisticas() {
    final activos =
        _docentes.where(_activo).length;

    return Wrap(
      spacing: 15,
      runSpacing: 15,
      children: [
        _tarjeta(
          'Total de docentes',
          _docentes.length,
          Icons.groups,
          azul,
        ),
        _tarjeta(
          'Docentes activos',
          activos,
          Icons.verified_user,
          Colors.green.shade700,
        ),
        _tarjeta(
          'Docentes inactivos',
          _docentes.length - activos,
          Icons.person_off,
          Colors.red.shade700,
        ),
      ],
    );
  }

  // ==========================================
  // BUSCADOR Y FILTROS
  // ==========================================

  Widget _buscador() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFD5DFEB),
        ),
      ),
      child: Column(
        children: [
          TextField(
            controller: _buscarController,
            onChanged: (valor) {
              setState(() => _busqueda = valor);
            },
            decoration: InputDecoration(
              hintText:
              'Buscar por nombre, correo, especialidad '
                  'o número de empleado...',
              prefixIcon: const Icon(
                Icons.search,
                color: azul,
              ),
              suffixIcon: IconButton(
                icon: const Icon(Icons.close),
                onPressed: () {
                  _buscarController.clear();
                  setState(() => _busqueda = '');
                },
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
          const SizedBox(height: 15),
          DropdownButtonFormField<String>(
            key: ValueKey(_estado),
            initialValue: _estado,
            decoration: const InputDecoration(
              labelText: 'Estado del docente',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(
                value: 'Todos',
                child: Text('Todos'),
              ),
              DropdownMenuItem(
                value: 'Activos',
                child: Text('Activos'),
              ),
              DropdownMenuItem(
                value: 'Inactivos',
                child: Text('Inactivos'),
              ),
            ],
            onChanged: (valor) {
              setState(() {
                _estado = valor ?? 'Todos';
              });
            },
          ),
        ],
      ),
    );
  }

  // ==========================================
  // ACCIONES ADMINISTRATIVAS
  // ==========================================

  Widget _acciones() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFD5DFEB),
        ),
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
          const SizedBox(height: 15),
          ElevatedButton.icon(
            onPressed:
            _ocupado ? null : _registrarDocente,
            icon: const Icon(Icons.person_add),
            label: const Text('Registrar docente'),
            style: ElevatedButton.styleFrom(
              backgroundColor: azul,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 17,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // ESTADO DEL DOCENTE
  // ==========================================

  Widget _etiquetaEstado(bool activo) {
    final color = activo
        ? Colors.green.shade700
        : Colors.red.shade700;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 13,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: activo
            ? Colors.green.shade50
            : Colors.red.shade50,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        activo ? 'Activo' : 'Inactivo',
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  // ==========================================
  // TABLA DE DOCENTES
  // ==========================================

  Widget _tabla() {
    final docentes = _filtrados;

    if (_cargando) {
      return const Padding(
        padding: EdgeInsets.all(40),
        child: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (docentes.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(40),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Column(
          children: [
            Icon(
              Icons.person_search,
              color: Colors.grey,
              size: 55,
            ),
            SizedBox(height: 15),
            Text(
              'No se encontraron docentes.',
              style: TextStyle(
                color: Colors.grey,
                fontSize: 16,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFD5DFEB),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minWidth: constraints.maxWidth,
              ),
              child: DataTable(
                headingRowColor:
                WidgetStatePropertyAll(
                  azul.withValues(alpha: 0.08),
                ),
                headingTextStyle: const TextStyle(
                  color: azul,
                  fontWeight: FontWeight.bold,
                ),
                columnSpacing: 25,
                dataRowMinHeight: 65,
                dataRowMaxHeight: 85,
                columns: const [
                  DataColumn(
                    label: Text('N.º empleado'),
                  ),
                  DataColumn(
                    label: Text('Docente'),
                  ),
                  DataColumn(
                    label: Text('Correo'),
                  ),
                  DataColumn(
                    label: Text('Especialidad'),
                  ),
                  DataColumn(
                    label: Text('Teléfono'),
                  ),
                  DataColumn(
                    label: Text('Estado'),
                  ),
                ],
                rows: docentes.map((docente) {
                  final perfil = _perfil(docente);

                  return DataRow(
                    cells: [
                      DataCell(
                        Text(_texto(
                          docente['numero_empleado'],
                        )),
                      ),
                      DataCell(
                        Text(_nombreCompleto(docente)),
                      ),
                      DataCell(
                        Text(_texto(perfil['correo'])),
                      ),
                      DataCell(
                        SizedBox(
                          width: 200,
                          child: Text(
                            _texto(
                              docente['especialidad'],
                            ),
                          ),
                        ),
                      ),
                      DataCell(
                        Text(_texto(docente['telefono'])),
                      ),
                      DataCell(
                        _etiquetaEstado(_activo(docente)),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          );
        },
      ),
    );
  }

  // ==========================================
  // INTERFAZ PRINCIPAL
  // ==========================================

  @override
  Widget build(BuildContext context) {
    return Container(
      color: fondo,
      width: double.infinity,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(25),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Administración de docentes',
                    style: TextStyle(
                      color: azul,
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Actualizar información',
                  onPressed: _cargando
                      ? null
                      : _cargarDocentes,
                  icon: const Icon(
                    Icons.refresh,
                    color: azul,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Registro y consulta de docentes '
                  'del sistema institucional.',
              style: TextStyle(
                color: Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 22),
            _estadisticas(),
            const SizedBox(height: 22),
            _buscador(),
            const SizedBox(height: 18),
            _acciones(),
            const SizedBox(height: 20),
            if (_error.isNotEmpty)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 15),
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _error,
                  style: TextStyle(
                    color: Colors.red.shade700,
                  ),
                ),
              ),
            Text(
              'Total de docentes encontrados: '
                  '${_filtrados.length}',
              style: const TextStyle(
                color: azul,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 15),
            _tabla(),
          ],
        ),
      ),
    );
  }
}

// ==========================================
// FORMULARIO DE REGISTRO DOCENTE
// ==========================================

class _FormularioDocente extends StatefulWidget {
  final DocenteAdminService service;

  const _FormularioDocente({
    required this.service,
  });

  @override
  State<_FormularioDocente> createState() =>
      _FormularioDocenteState();
}

class _FormularioDocenteState
    extends State<_FormularioDocente> {
  static const Color azul = Color(0xFF153C70);

  final _formKey = GlobalKey<FormState>();

  final _nombre = TextEditingController();
  final _apellidos = TextEditingController();
  final _numeroEmpleado = TextEditingController();
  final _especialidad = TextEditingController();
  final _telefono = TextEditingController();
  final _correo = TextEditingController();
  final _password = TextEditingController();
  final _confirmarPassword = TextEditingController();

  bool _guardando = false;
  bool _ocultarPassword = true;
  bool _ocultarConfirmacion = true;

  String _error = '';

  @override
  void dispose() {
    _nombre.dispose();
    _apellidos.dispose();
    _numeroEmpleado.dispose();
    _especialidad.dispose();
    _telefono.dispose();
    _correo.dispose();
    _password.dispose();
    _confirmarPassword.dispose();

    super.dispose();
  }

  InputDecoration _decoracion(
      String etiqueta,
      IconData icono, {
        Widget? suffixIcon,
      }) {
    return InputDecoration(
      labelText: etiqueta,
      prefixIcon: Icon(icono, color: azul),
      suffixIcon: suffixIcon,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
      ),
      errorStyle: const TextStyle(
        color: Colors.red,
      ),
    );
  }

  String? _obligatorio(String? valor) {
    if (valor == null || valor.trim().isEmpty) {
      return 'Este campo es obligatorio.';
    }

    return null;
  }

  Widget _campo(
      TextEditingController controller,
      String etiqueta,
      IconData icono, {
        bool obligatorio = false,
      }) {
    return TextFormField(
      controller: controller,
      enabled: !_guardando,
      decoration: _decoracion(etiqueta, icono),
      validator: obligatorio ? _obligatorio : null,
    );
  }

  // ==========================================
  // ENVIAR FORMULARIO MEDIANTE POST
  // ==========================================

  Future<void> _guardar() async {
    if (_guardando) return;

    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _guardando = true;
      _error = '';
    });

    try {
      final resultado =
      await widget.service.registrarDocente(
        nombre: _nombre.text,
        apellidos: _apellidos.text,
        correo: _correo.text,
        password: _password.text,
        numeroEmpleado: _numeroEmpleado.text,
        especialidad: _especialidad.text,
        telefono: _telefono.text,
      );

      if (!mounted) return;

      Navigator.of(context).pop(resultado);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString().replaceFirst(
          'Exception: ',
          '',
        );

        _guardando = false;
      });
    }
  }

  // ==========================================
  // INTERFAZ DEL FORMULARIO
  // ==========================================

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_guardando,
      child: AlertDialog(
        title: const Row(
          children: [
            Icon(
              Icons.person_add,
              color: azul,
              size: 30,
            ),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'Registrar nuevo docente',
                style: TextStyle(
                  color: azul,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 570,
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Datos personales y laborales',
                    style: TextStyle(
                      color: azul,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 18),

                  _campo(
                    _nombre,
                    'Nombre(s) *',
                    Icons.person,
                    obligatorio: true,
                  ),
                  const SizedBox(height: 15),

                  _campo(
                    _apellidos,
                    'Apellidos *',
                    Icons.person_outline,
                    obligatorio: true,
                  ),
                  const SizedBox(height: 15),

                  _campo(
                    _numeroEmpleado,
                    'Número de empleado *',
                    Icons.badge,
                    obligatorio: true,
                  ),
                  const SizedBox(height: 15),

                  _campo(
                    _especialidad,
                    'Especialidad',
                    Icons.school,
                  ),
                  const SizedBox(height: 15),

                  TextFormField(
                    controller: _telefono,
                    enabled: !_guardando,
                    keyboardType: TextInputType.phone,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(10),
                    ],
                    decoration: _decoracion(
                      'Teléfono',
                      Icons.phone,
                    ),
                    validator: (valor) {
                      if (valor != null &&
                          valor.isNotEmpty &&
                          valor.length != 10) {
                        return 'Ingresa 10 dígitos.';
                      }

                      return null;
                    },
                  ),

                  const SizedBox(height: 20),
                  const Divider(),
                  const SizedBox(height: 12),

                  const Text(
                    'Datos de acceso al sistema',
                    style: TextStyle(
                      color: azul,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 18),

                  TextFormField(
                    controller: _correo,
                    enabled: !_guardando,
                    keyboardType:
                    TextInputType.emailAddress,
                    decoration: _decoracion(
                      'Correo electrónico *',
                      Icons.email,
                    ),
                    validator: (valor) {
                      if (valor == null ||
                          valor.trim().isEmpty) {
                        return 'Ingresa el correo.';
                      }

                      final formato = RegExp(
                        r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                      );

                      if (!formato.hasMatch(
                        valor.trim(),
                      )) {
                        return 'Correo electrónico no válido.';
                      }

                      return null;
                    },
                  ),
                  const SizedBox(height: 15),

                  TextFormField(
                    controller: _password,
                    enabled: !_guardando,
                    obscureText: _ocultarPassword,
                    decoration: _decoracion(
                      'Contraseña inicial *',
                      Icons.lock,
                      suffixIcon: IconButton(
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
                        return 'Mínimo 8 caracteres.';
                      }

                      return null;
                    },
                  ),
                  const SizedBox(height: 15),

                  TextFormField(
                    controller: _confirmarPassword,
                    enabled: !_guardando,
                    obscureText: _ocultarConfirmacion,
                    decoration: _decoracion(
                      'Confirmar contraseña *',
                      Icons.lock_outline,
                      suffixIcon: IconButton(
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
                        return 'Confirma la contraseña.';
                      }

                      if (valor != _password.text) {
                        return 'Las contraseñas no coinciden.';
                      }

                      return null;
                    },
                  ),

                  const SizedBox(height: 20),

                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: azul.withValues(alpha: 0.07),
                      borderRadius:
                      BorderRadius.circular(8),
                    ),
                    child: const Column(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Rol asignado: Docente',
                          style: TextStyle(
                            color: azul,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Estado inicial: Activo',
                          style: TextStyle(
                            color: Colors.green,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  const Text(
                    '* Campos obligatorios',
                    style: TextStyle(
                      color: Colors.grey,
                      fontSize: 12,
                    ),
                  ),

                  if (_error.isNotEmpty) ...[
                    const SizedBox(height: 15),
                    Container(
                      width: double.infinity,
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
                              _error,
                              style: const TextStyle(
                                color: Colors.red,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _guardando
                ? null
                : () => Navigator.of(context).pop(),
            child: const Text('Cancelar'),
          ),
          ElevatedButton.icon(
            onPressed: _guardando ? null : _guardar,
            icon: _guardando
                ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
              ),
            )
                : const Icon(Icons.save),
            label: Text(
              _guardando
                  ? 'Registrando...'
                  : 'Registrar docente',
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: azul,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 15,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
