import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../services/credencial_service.dart';

class CredencialScreen extends StatefulWidget {
  const CredencialScreen({super.key});

  @override
  State<CredencialScreen> createState() =>
      _CredencialScreenState();
}

class _CredencialScreenState
    extends State<CredencialScreen> {
  static const Color azul = Color(0xFF153C70);
  static const Color fondo = Color(0xFFF0F4F8);

  final CredencialService _service = CredencialService();

  final TextEditingController _buscarController =
  TextEditingController();

  final ScrollController _horizontal =
  ScrollController();

  List<Map<String, dynamic>> _alumnos = [];

  int? _seleccionadoId;

  String _filtroEstado = 'Todos';

  bool _cargando = true;
  bool _ocupado = false;

  String? _error;

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  @override
  void dispose() {
    _buscarController.dispose();
    _horizontal.dispose();
    super.dispose();
  }

  // ==========================================
  // FUNCIONES AUXILIARES
  // ==========================================

  Map<String, dynamic> _map(dynamic valor) {
    if (valor is Map) {
      return Map<String, dynamic>.from(valor);
    }

    return {};
  }

  String _txt(dynamic valor) {
    return valor?.toString() ?? '';
  }

  int? _id(dynamic valor) {
    return int.tryParse(_txt(valor));
  }

  String _nombre(Map<String, dynamic> alumno) {
    final perfil = _map(alumno['perfiles']);

    return '${_txt(perfil['nombre'])} '
        '${_txt(perfil['apellidos'])}'
        .trim();
  }

  bool _alumnoActivo(Map<String, dynamic> alumno) {
    return _map(alumno['perfiles'])['activo'] == true;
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
  // CARGAR INFORMACIÓN
  // ==========================================

  Future<void> _cargarDatos() async {
    if (!mounted) return;

    setState(() {
      _cargando = true;
      _error = null;
    });

    try {
      final datos = await _service.obtenerAlumnos();

      if (!mounted) return;

      setState(() {
        _alumnos = datos;

        if (!_alumnos.any(
              (a) => _id(a['id']) == _seleccionadoId,
        )) {
          _seleccionadoId = null;
        }
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = 'No fue posible cargar los datos: $e';
      });
    } finally {
      if (mounted) {
        setState(() => _cargando = false);
      }
    }
  }

  // ==========================================
  // BÚSQUEDA Y FILTRADO
  // ==========================================

  List<Map<String, dynamic>> get _filtrados {
    final texto =
    _buscarController.text.trim().toLowerCase();

    return _alumnos.where((alumno) {
      final nombre = _nombre(alumno).toLowerCase();

      final matricula =
      _txt(alumno['matricula']).toLowerCase();

      final estado =
      _service.obtenerEstadoCredencial(alumno);

      final coincideTexto =
          nombre.contains(texto) ||
              matricula.contains(texto);

      final coincideEstado =
          _filtroEstado == 'Todos' ||
              estado == _filtroEstado;

      return coincideTexto && coincideEstado;
    }).toList();
  }

  Map<String, dynamic>? get _seleccionado {
    for (final alumno in _filtrados) {
      if (_id(alumno['id']) == _seleccionadoId) {
        return alumno;
      }
    }

    return null;
  }

  int _contarEstado(String estado) {
    return _alumnos.where((alumno) {
      return _service.obtenerEstadoCredencial(alumno)
          == estado;
    }).length;
  }

  void _limpiarFiltros() {
    setState(() {
      _buscarController.clear();
      _filtroEstado = 'Todos';
      _seleccionadoId = null;
    });
  }

  // ==========================================
  // GENERAR CREDENCIAL
  // ==========================================

  Future<void> _generar(
      Map<String, dynamic> alumno,
      ) async {
    if (_ocupado) return;

    final alumnoId = _id(alumno['id']);

    if (alumnoId == null) return;

    if (!_alumnoActivo(alumno)) {
      _aviso(
        'El estudiante se encuentra inactivo.',
        error: true,
      );
      return;
    }

    final hoy = DateTime.now();

    final manana = DateTime(
      hoy.year,
      hoy.month,
      hoy.day + 1,
    );

    final vencimiento = await showDatePicker(
      context: context,
      initialDate: DateTime(
        hoy.year + 1,
        hoy.month,
        hoy.day,
      ),
      firstDate: manana,
      lastDate: DateTime(hoy.year + 5, 12, 31),
      helpText: 'Seleccionar fecha de vencimiento',
      cancelText: 'Cancelar',
      confirmText: 'Aceptar',
    );

    if (vencimiento == null || !mounted) return;

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(
          Icons.badge,
          color: azul,
          size: 48,
        ),
        title: const Text('Generar credencial'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment:
          CrossAxisAlignment.start,
          children: [
            Text('Estudiante: ${_nombre(alumno)}'),
            const SizedBox(height: 10),
            Text(
              'Matrícula: ${alumno['matricula']}',
            ),
            const SizedBox(height: 10),
            Text(
              'Vencimiento: '
                  '${_service.mostrarFecha(vencimiento)}',
            ),
            const SizedBox(height: 15),
            const Text(
              'Se generará un código QR único '
                  'para la credencial digital.',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: azul,
            ),
            onPressed: () =>
                Navigator.pop(ctx, true),
            icon: const Icon(Icons.add),
            label: const Text('Generar'),
          ),
        ],
      ),
    );

    if (confirmar != true || !mounted) return;

    setState(() => _ocupado = true);

    try {
      await _service.generarCredencial(
        alumnoId: alumnoId,
        fechaVencimiento: vencimiento,
      );

      await _cargarDatos();

      _aviso('Credencial generada correctamente.');
    } catch (e) {
      _aviso(
        'No fue posible generar la credencial: $e',
        error: true,
      );
    } finally {
      if (mounted) {
        setState(() => _ocupado = false);
      }
    }
  }

  // ==========================================
  // ACTIVAR Y DESACTIVAR CREDENCIAL
  // ==========================================

  Future<void> _cambiarEstado(
      Map<String, dynamic> alumno,
      bool activar,
      ) async {
    if (_ocupado) return;

    final credencial =
    _service.extraerCredencial(alumno);

    if (credencial == null) return;

    final credencialId = _id(credencial['id']);

    if (credencialId == null) return;

    final accion =
    activar ? 'Reactivar' : 'Desactivar';

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('$accion credencial'),
        content: Text(
          '¿Deseas ${accion.toLowerCase()} '
              'la credencial de ${_nombre(alumno)}?',
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: activar
                  ? Colors.green.shade700
                  : Colors.red.shade700,
            ),
            onPressed: () =>
                Navigator.pop(ctx, true),
            child: Text(accion),
          ),
        ],
      ),
    );

    if (confirmar != true || !mounted) return;

    setState(() => _ocupado = true);

    try {
      await _service.cambiarEstadoCredencial(
        credencialId: credencialId,
        activa: activar,
      );

      await _cargarDatos();

      _aviso(
        activar
            ? 'Credencial reactivada correctamente.'
            : 'Credencial desactivada correctamente.',
      );
    } catch (e) {
      _aviso(
        'No fue posible modificar la credencial: $e',
        error: true,
      );
    } finally {
      if (mounted) {
        setState(() => _ocupado = false);
      }
    }
  }

  // ==========================================
  // COLORES SEGÚN ESTADO
  // ==========================================

  Color _colorEstado(String estado) {
    switch (estado) {
      case 'Activa':
        return Colors.green.shade700;

      case 'Inactiva':
        return Colors.red.shade700;

      case 'Vencida':
        return Colors.orange.shade800;

      default:
        return Colors.blueGrey;
    }
  }

  Widget _etiquetaEstado(String estado) {
    final color = _colorEstado(estado);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: color.withAlpha(25),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        estado,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // ==========================================
  // FOTOGRAFÍA
  // ==========================================

  Widget _fotoVacia() {
    return Container(
      width: 105,
      height: 130,
      decoration: BoxDecoration(
        color: const Color(0xFFE1EBF7),
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Icon(
        Icons.person,
        size: 65,
        color: azul,
      ),
    );
  }

  Widget _fotografia(String ruta) {
    if (ruta.isEmpty) return _fotoVacia();

    return FutureBuilder<String?>(
      future: _service.obtenerUrlFotografia(ruta),
      builder: (context, snapshot) {
        if (snapshot.connectionState ==
            ConnectionState.waiting) {
          return const SizedBox(
            width: 105,
            height: 130,
            child: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        final url = snapshot.data;

        if (url == null || snapshot.hasError) {
          return _fotoVacia();
        }

        return ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.network(
            url,
            width: 105,
            height: 130,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) =>
                _fotoVacia(),
          ),
        );
      },
    );
  }

  // ==========================================
  // CONSULTAR CREDENCIAL DIGITAL
  // ==========================================

  Future<void> _consultar(
      Map<String, dynamic> alumno,
      ) async {
    final credencial =
    _service.extraerCredencial(alumno);

    if (credencial == null) return;

    final perfil = _map(alumno['perfiles']);
    final grupo = _map(alumno['grupos']);
    final carrera = _map(grupo['carreras']);

    final estado =
    _service.obtenerEstadoCredencial(alumno);

    final codigo = _txt(credencial['codigo_qr']);

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'Credencial digital estudiantil',
          style: TextStyle(
            color: azul,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: SizedBox(
          width: 540,
          child: SingleChildScrollView(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: azul),
                borderRadius:
                BorderRadius.circular(15),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    color: azul,
                    padding: const EdgeInsets.all(18),
                    child: const Column(
                      children: [
                        Icon(
                          Icons.school,
                          size: 42,
                          color: Colors.white,
                        ),
                        Text(
                          'SIGCE',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'Sistema Integral de Gestión '
                              'y Control Escolar',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      children: [
                        const Text(
                          'CREDENCIAL ESTUDIANTIL',
                          style: TextStyle(
                            color: azul,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Row(
                          crossAxisAlignment:
                          CrossAxisAlignment.start,
                          children: [
                            _fotografia(
                              _txt(perfil['foto_perfil']),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _nombre(alumno),
                                    style: const TextStyle(
                                      color: azul,
                                      fontSize: 18,
                                      fontWeight:
                                      FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Matrícula: '
                                        '${alumno['matricula']}',
                                  ),
                                  Text(
                                    'Carrera: '
                                        '${_txt(carrera['nombre'])}',
                                  ),
                                  Text(
                                    'Semestre: '
                                        '${_txt(grupo['semestre'])}',
                                  ),
                                  Text(
                                    'Grupo: '
                                        '${_txt(grupo['nombre'])}',
                                  ),
                                  Text(
                                    'Turno: '
                                        '${_txt(grupo['turno'])}',
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 15),
                        const Divider(),
                        Text(
                          'Emisión: '
                              '${_service.mostrarFecha(credencial['fecha_emision'])}',
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Vencimiento: '
                              '${_service.mostrarFecha(credencial['fecha_vencimiento'])}',
                        ),
                        const SizedBox(height: 12),
                        _etiquetaEstado(estado),
                        const SizedBox(height: 15),
                        if (estado == 'Activa' &&
                            codigo.isNotEmpty)
                          QrImageView(
                            data: codigo,
                            version: QrVersions.auto,
                            size: 160,
                            backgroundColor: Colors.white,
                          )
                        else
                          const Column(
                            children: [
                              Icon(
                                Icons.qr_code,
                                size: 75,
                                color: Colors.grey,
                              ),
                              Text(
                                'Código QR no disponible '
                                    'para su uso.',
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                  Container(
                    width: double.infinity,
                    color: azul,
                    padding: const EdgeInsets.all(12),
                    child: const Text(
                      'Identificación escolar digital',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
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
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // TARJETAS ESTADÍSTICAS
  // ==========================================

  Widget _tarjeta(
      String titulo,
      int cantidad,
      IconData icono,
      Color color,
      ) {
    return Container(
      width: 185,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFD0DCEB),
        ),
      ),
      child: Column(
        crossAxisAlignment:
        CrossAxisAlignment.start,
        children: [
          Icon(icono, color: color, size: 30),
          const SizedBox(height: 10),
          Text(
            '$cantidad',
            style: TextStyle(
              color: color,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(titulo),
        ],
      ),
    );
  }

  Widget _estadisticas() {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        _tarjeta(
          'Total de estudiantes',
          _alumnos.length,
          Icons.groups,
          azul,
        ),
        _tarjeta(
          'Credenciales activas',
          _contarEstado('Activa'),
          Icons.verified_user,
          Colors.green.shade700,
        ),
        _tarjeta(
          'Sin generar',
          _contarEstado('Sin generar'),
          Icons.badge_outlined,
          Colors.blueGrey,
        ),
        _tarjeta(
          'Credenciales inactivas',
          _contarEstado('Inactiva'),
          Icons.block,
          Colors.red.shade700,
        ),
        _tarjeta(
          'Credenciales vencidas',
          _contarEstado('Vencida'),
          Icons.event_busy,
          Colors.orange.shade800,
        ),
      ],
    );
  }

  // ==========================================
  // BÚSQUEDA Y FILTROS
  // ==========================================

  Widget _busqueda() {
    return Column(
      crossAxisAlignment:
      CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _buscarController,
          onChanged: (valor) {
            setState(() {
              _seleccionadoId = null;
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
              onPressed: _limpiarFiltros,
              icon: const Icon(Icons.close),
            ),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius:
              BorderRadius.circular(10),
            ),
          ),
        ),
        const SizedBox(height: 15),
        Wrap(
          spacing: 15,
          runSpacing: 10,
          crossAxisAlignment:
          WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: 240,
              child: DropdownButtonFormField<String>(
                initialValue: _filtroEstado,
                decoration: const InputDecoration(
                  labelText: 'Estado de credencial',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(),
                ),
                items: [
                  'Todos',
                  'Activa',
                  'Inactiva',
                  'Vencida',
                  'Sin generar',
                ].map((estado) {
                  return DropdownMenuItem(
                    value: estado,
                    child: Text(estado),
                  );
                }).toList(),
                onChanged: (valor) {
                  setState(() {
                    _filtroEstado = valor ?? 'Todos';
                    _seleccionadoId = null;
                  });
                },
                key: ValueKey(_filtroEstado),
              ),
            ),
            TextButton.icon(
              onPressed: _limpiarFiltros,
              icon: const Icon(Icons.filter_alt_off),
              label: const Text('Limpiar filtros'),
            ),
          ],
        ),
      ],
    );
  }

  // ==========================================
  // BOTONES ADMINISTRATIVOS
  // ==========================================

  Widget _boton(
      String titulo,
      IconData icono,
      Color color,
      VoidCallback? accion,
      ) {
    return FilledButton.icon(
      style: FilledButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 14,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
      onPressed: accion,
      icon: Icon(icono, size: 20),
      label: Text(titulo),
    );
  }

  Widget _acciones() {
    final alumno = _seleccionado;

    final credencial = alumno == null
        ? null
        : _service.extraerCredencial(alumno);

    final estado = alumno == null
        ? ''
        : _service.obtenerEstadoCredencial(alumno);

    final habilitado =
        alumno != null && !_ocupado && !_cargando;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: const Color(0xFFD0DCEB),
        ),
      ),
      child: Column(
        crossAxisAlignment:
        CrossAxisAlignment.start,
        children: [
          const Text(
            'Acciones administrativas',
            style: TextStyle(
              color: azul,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          if (alumno == null)
            const Text(
              'Selecciona un estudiante de la tabla '
                  'para habilitar las acciones.',
            )
          else
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFE1EBF7),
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
                      '${_nombre(alumno)} | '
                          'Matrícula: ${alumno['matricula']}',
                      style: const TextStyle(
                        color: azul,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () {
                      setState(() {
                        _seleccionadoId = null;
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
              _boton(
                'Generar credencial',
                Icons.add_card,
                azul,
                habilitado &&
                    credencial == null &&
                    _alumnoActivo(alumno)
                    ? () => _generar(alumno)
                    : null,
              ),
              _boton(
                'Consultar',
                Icons.visibility,
                Colors.blue.shade700,
                habilitado &&
                    credencial != null
                    ? () => _consultar(alumno)
                    : null,
              ),
              _boton(
                'Desactivar',
                Icons.block,
                Colors.red.shade700,
                habilitado &&
                    credencial?['activa'] == true
                    ? () => _cambiarEstado(alumno, false)
                    : null,
              ),
              _boton(
                'Reactivar',
                Icons.check_circle,
                Colors.green.shade700,
                habilitado &&
                    _alumnoActivo(alumno) &&
                    estado == 'Inactiva' &&
                    credencial?['activa'] == false
                    ? () => _cambiarEstado(alumno, true)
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
  // TABLA DE ESTUDIANTES
  // ==========================================

  Widget _tabla() {
    final alumnos = _filtrados;

    if (alumnos.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(35),
        child: Center(
          child: Column(
            children: [
              Icon(
                Icons.search_off,
                size: 55,
                color: Colors.grey,
              ),
              SizedBox(height: 10),
              Text('No se encontraron estudiantes.'),
            ],
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        return Card(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: Scrollbar(
            controller: _horizontal,
            thumbVisibility: true,
            trackVisibility: true,
            interactive: true,
            child: SingleChildScrollView(
              controller: _horizontal,
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minWidth: constraints.maxWidth,
                ),
                child: Padding(
                  padding: const EdgeInsets.only(
                    bottom: 14,
                  ),
                  child: DataTable(
                    headingRowColor:
                    const WidgetStatePropertyAll(
                      Color(0xFFE1EBF7),
                    ),
                    headingTextStyle:
                    const TextStyle(
                      color: azul,
                      fontWeight: FontWeight.bold,
                    ),
                    columnSpacing: 25,
                    dataRowMinHeight: 60,
                    dataRowMaxHeight: 85,
                    columns: const [
                      DataColumn(label: Text('Matrícula')),
                      DataColumn(label: Text('Estudiante')),
                      DataColumn(label: Text('Carrera')),
                      DataColumn(label: Text('Grupo')),
                      DataColumn(label: Text('Alumno')),
                      DataColumn(label: Text('Credencial')),
                      DataColumn(label: Text('Emisión')),
                      DataColumn(label: Text('Vencimiento')),
                    ],
                    rows: alumnos.map((alumno) {
                      final id = _id(alumno['id']);

                      final grupo =
                      _map(alumno['grupos']);

                      final carrera =
                      _map(grupo['carreras']);

                      final credencial =
                      _service.extraerCredencial(alumno);

                      final estado =
                      _service.obtenerEstadoCredencial(
                        alumno,
                      );

                      return DataRow(
                        selected:
                        _seleccionadoId == id,
                        onSelectChanged: _ocupado
                            ? null
                            : (seleccionado) {
                          setState(() {
                            _seleccionadoId =
                            seleccionado == true
                                ? id
                                : null;
                          });
                        },
                        cells: [
                          DataCell(
                            Text(_txt(alumno['matricula'])),
                          ),
                          DataCell(
                            Text(_nombre(alumno)),
                          ),
                          DataCell(
                            SizedBox(
                              width: 230,
                              child: Text(
                                _txt(carrera['nombre']),
                              ),
                            ),
                          ),
                          DataCell(
                            Text(_txt(grupo['nombre'])),
                          ),
                          DataCell(
                            Text(
                              _alumnoActivo(alumno)
                                  ? 'Activo'
                                  : 'Inactivo',
                            ),
                          ),
                          DataCell(
                            _etiquetaEstado(estado),
                          ),
                          DataCell(
                            Text(
                              credencial == null
                                  ? '—'
                                  : _service.mostrarFecha(
                                credencial['fecha_emision'],
                              ),
                            ),
                          ),
                          DataCell(
                            Text(
                              credencial == null
                                  ? '—'
                                  : _service.mostrarFecha(
                                credencial['fecha_vencimiento'],
                              ),
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // ==========================================
  // INTERFAZ PRINCIPAL
  // ==========================================

  @override
  Widget build(BuildContext context) {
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
          padding: const EdgeInsets.all(25),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                color: Colors.red,
                size: 50,
              ),
              const SizedBox(height: 15),
              Text(
                _error ?? '',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 15),
              FilledButton.icon(
                onPressed: _cargarDatos,
                icon: const Icon(Icons.refresh),
                label: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      color: fondo,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(25),
        child: Column(
          crossAxisAlignment:
          CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Administración de credenciales',
                    style: TextStyle(
                      color: azul,
                      fontSize: 27,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Actualizar información',
                  onPressed:
                  _ocupado ? null : _cargarDatos,
                  icon: const Icon(
                    Icons.refresh,
                    color: azul,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Genera, consulta y administra las '
                  'credenciales digitales de los estudiantes.',
            ),
            const SizedBox(height: 22),
            _estadisticas(),
            const SizedBox(height: 22),
            _busqueda(),
            const SizedBox(height: 22),
            _acciones(),
            const SizedBox(height: 20),
            Text(
              'Total de estudiantes encontrados: '
                  '${_filtrados.length}',
              style: const TextStyle(
                color: azul,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Selecciona una fila o marca su casilla. '
                  'Utiliza la barra inferior para '
                  'desplazarte horizontalmente.',
              style: TextStyle(
                color: Colors.grey,
                fontSize: 13,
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
