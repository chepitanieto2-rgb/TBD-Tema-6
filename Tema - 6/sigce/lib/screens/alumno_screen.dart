import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/alumno.dart';
import '../services/alumno_service.dart';
import '../services/foto_service.dart';
import 'login_screen.dart';
import 'camera_screen.dart';

class AlumnoScreen extends StatefulWidget {
  const AlumnoScreen({super.key});

  @override
  State<AlumnoScreen> createState() => _AlumnoScreenState();
}

class _AlumnoScreenState extends State<AlumnoScreen> {
  static const Color azul = Color(0xFF0B528B);
  static const Color fondo = Color(0xFFF3F6FA);

  final AlumnoService _alumnoService = AlumnoService();
  final FotoService _fotoService = FotoService();

  Alumno? _alumno;
  String? _urlFoto;
  String? _error;

  bool _cargando = true;
  bool _subiendoFoto = false;

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  // CONSULTAR INFORMACIÓN DEL ESTUDIANTE
  Future<void> _cargarDatos() async {
    setState(() {
      _cargando = true;
      _error = null;
    });

    try {
      final alumno =
      await _alumnoService.obtenerAlumnoActual();

      String? urlFoto;

      if (alumno.fotoPerfil != null &&
          alumno.fotoPerfil!.isNotEmpty) {
        try {
          urlFoto = await _fotoService.obtenerUrlFoto(
            alumno.fotoPerfil!,
          );
        } catch (_) {
          urlFoto = null;
        }
      }

      if (!mounted) return;

      setState(() {
        _alumno = alumno;
        _urlFoto = urlFoto;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = 'No fue posible consultar los datos.';
      });
    } finally {
      if (mounted) {
        setState(() => _cargando = false);
      }
    }
  }

  // SELECCIONAR O CAPTURAR FOTOGRAFÍA
  Future<void> _cambiarFoto(bool usarCamara) async {
    if (_subiendoFoto) return;

    setState(() => _subiendoFoto = true);

    try {

      final XFile? archivo;

      if (usarCamara) {
        archivo = await Navigator.of(context).push<XFile>(
          MaterialPageRoute(
            builder: (_) => const CameraScreen(),
          ),
        );
      } else {
        archivo = await _fotoService.seleccionarFoto();
      }

      if (archivo == null || !mounted) return;

      final bytes = await archivo.readAsBytes();

      if (!mounted) return;

      final confirmar = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Confirmar fotografía'),
          content: Image.memory(
            bytes,
            height: 220,
            fit: BoxFit.contain,
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () =>
                  Navigator.pop(context, true),
              child: const Text('Guardar'),
            ),
          ],
        ),
      );

      if (confirmar != true || !mounted) return;

      await _fotoService.subirFoto(archivo);
      await _cargarDatos();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Fotografía actualizada correctamente.',
          ),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No fue posible actualizar la fotografía. '
                'Verifica el formato y los permisos.',
          ),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _subiendoFoto = false);
      }
    }
  }

  // CERRAR SESIÓN
  Future<void> _cerrarSesion() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cerrar sesión'),
        content: const Text(
          '¿Deseas salir del sistema SIGCE?',
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () =>
                Navigator.pop(context, true),
            child: const Text('Salir'),
          ),
        ],
      ),
    );

    if (confirmar != true || !mounted) return;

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
      debugPrint('ERROR AL CERRAR SESIÓN:');
      debugPrint(e.toString());

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No fue posible cerrar sesión.'),
        ),
      );
    }
  }

  // MOSTRAR UN CAMPO DE INFORMACIÓN
  Widget _dato(String etiqueta, String valor) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            etiqueta,
            style: const TextStyle(
              color: Color(0xFF475569),
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            valor.isEmpty ? 'No registrado' : valor,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  // FOTOGRAFÍA DE PERFIL
  Widget _fotografia(double radio) {
    return CircleAvatar(
      radius: radio,
      backgroundColor: const Color(0xFFE4EDF5),
      child: _urlFoto == null
          ? Icon(
        Icons.person,
        size: radio,
        color: azul,
      )
          : ClipOval(
        child: Image.network(
          _urlFoto!,
          width: radio * 2,
          height: radio * 2,
          fit: BoxFit.cover,
          errorBuilder: (_, error, stackTrace) =>
              Icon(
                Icons.person,
                size: radio,
                color: azul,
              ),
        ),
      ),
    );
  }

  // CONTENEDOR DE CADA SECCIÓN
  Widget _seccion({
    required String titulo,
    required IconData icono,
    required Widget contenido,
  }) {
    return Card(
      color: Colors.white,
      elevation: 2,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icono, color: azul),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    titulo,
                    style: const TextStyle(
                      color: azul,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 20),
            contenido,
          ],
        ),
      ),
    );
  }

  // SECCIÓN DE DATOS PERSONALES
  Widget _datosPersonales(Alumno alumno) {
    return _seccion(
      titulo: 'Mis datos',
      icono: Icons.person_outline,
      contenido: Column(
        children: [
          _fotografia(44),
          const SizedBox(height: 12),

          if (_subiendoFoto)
            const CircularProgressIndicator()
          else
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 10,
              runSpacing: 10,
              children: [
                OutlinedButton.icon(
                  onPressed: () => _cambiarFoto(false),
                  icon: const Icon(Icons.image_outlined),
                  label: const Text('Subir imagen'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _cambiarFoto(true),
                  icon: const Icon(Icons.camera_alt),
                  label: const Text('Tomar fotografía'),
                ),
              ],
            ),

          const SizedBox(height: 12),

          SizedBox(
            width: double.infinity,
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                _dato('Nombre', alumno.nombre),
                _dato('Apellidos', alumno.apellidos),
                _dato('Matrícula', alumno.matricula),
                _dato('Correo electrónico', alumno.correo),
                _dato('Teléfono', alumno.telefono),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // SECCIÓN DE DATOS ACADÉMICOS
  Widget _datosAcademicos(Alumno alumno) {
    return _seccion(
      titulo: 'Datos académicos',
      icono: Icons.school_outlined,
      contenido: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _dato('Carrera', alumno.carrera),
          _dato('Semestre', '${alumno.semestre}'),
          _dato('Grupo', alumno.grupo),
          _dato('Modalidad', alumno.turno),
          _dato('Periodo académico', alumno.periodo),
        ],
      ),
    );
  }

  // COMPROBAR VIGENCIA DE LA CREDENCIAL
  bool _credencialVigente(Alumno alumno) {
    final vencimiento = DateTime.tryParse(
      alumno.fechaVencimiento ?? '',
    );

    final ahora = DateTime.now();
    final hoy = DateTime(
      ahora.year,
      ahora.month,
      ahora.day,
    );

    return alumno.credencialActiva &&
        vencimiento != null &&
        !vencimiento.isBefore(hoy);
  }

  String _formatearFecha(String? valor) {
    final fecha = DateTime.tryParse(valor ?? '');
    if (fecha == null) return 'Sin fecha';
    final dia = fecha.day.toString().padLeft(2, '0');
    final mes = fecha.month.toString().padLeft(2, '0');
    return '$dia/$mes/${fecha.year}';
  }

  // SECCIÓN DE CREDENCIAL DIGITAL
  Widget _credencial(Alumno alumno) {
    final vigente = _credencialVigente(alumno);

    return _seccion(
      titulo: 'Mi credencial digital',
      icono: Icons.badge_outlined,
      contenido: Container(
        decoration: BoxDecoration(
          color: fondo,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: azul),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            Container(
              width: double.infinity,
              color: azul,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.school,
                    color: Colors.white,
                    size: 48,
                  ),
                  SizedBox(width: 8),
                  Flexible(child: Column(
                    children: [
                      Text(
                        'SIGCE',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'CREDENCIAL ESTUDIANTIL',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  )),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                children: [
                  _fotografia(32),
                  const SizedBox(height: 6),

                  Text(
                    alumno.nombreCompleto,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 8),
                  Text('Matrícula: ${alumno.matricula}'),

                  Text(
                    alumno.carrera,
                    textAlign: TextAlign.center,
                  ),

                  Text('Grupo: ${alumno.grupo}'),

                  const SizedBox(height: 8),

                  if (vigente &&
                      alumno.codigoQr != null &&
                      alumno.codigoQr!.isNotEmpty)
                    Container(
                      color: Colors.white,
                      padding: const EdgeInsets.all(8),
                      child: QrImageView(
                        data: alumno.codigoQr!,
                        version: QrVersions.auto,
                        size: 150,
                      ),
                    )
                  else
                    const Text(
                      'Código QR no disponible',
                      style: TextStyle(color: Colors.red),
                    ),

                  const SizedBox(height: 6),

                  Text(
                    vigente
                        ? 'Credencial vigente'
                        : 'Credencial no vigente',
                    style: TextStyle(
                      color: vigente
                          ? Colors.green
                          : Colors.red,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 6),

                  Text(
                    'Vigencia: '
                        '${_formatearFecha(alumno.fechaVencimiento)}',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // DISEÑO PRINCIPAL RESPONSIVO
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: fondo,

      appBar: AppBar(
        backgroundColor: azul,
        foregroundColor: Colors.white,
        title: const Text(
          'SIGCE | Estudiante',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            onPressed:
            _subiendoFoto ? null : _cargarDatos,
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualizar información',
          ),
          IconButton(
            onPressed:
            _subiendoFoto ? null : _cerrarSesion,
            icon: const Icon(Icons.logout),
            tooltip: 'Cerrar sesión',
          ),
        ],
      ),

      body: _cargando
          ? const Center(
        child: CircularProgressIndicator(),
      )
          : _error != null
          ? Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline,
              color: Colors.red,
              size: 50,
            ),
            const SizedBox(height: 12),
            Text(_error!),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _cargarDatos,
              child: const Text('Reintentar'),
            ),
          ],
        ),
      )
          : _alumno == null
          ? const Center(
        child: Text(
          'No se encontraron datos.',
        ),
      )
          : LayoutBuilder(
        builder: (context, constraints) {
          final pantallaAmplia =
              constraints.maxWidth >= 1050;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: ConstrainedBox(
                constraints:
                const BoxConstraints(
                  maxWidth: 1250,
                ),
                child: Column(
                  children: [
                    const Text(
                      'Módulo del estudiante',
                      textAlign:
                      TextAlign.center,
                      style: TextStyle(
                        color: azul,
                        fontSize: 26,
                        fontWeight:
                        FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 8),

                    Text(
                      'Bienvenido(a), '
                          '${_alumno!.nombre}',
                      style: const TextStyle(
                        fontSize: 17,
                      ),
                    ),

                    const SizedBox(height: 14),

                    if (pantallaAmplia)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: _datosPersonales(_alumno!),
                          ),
                          const SizedBox(width: 18),
                          Expanded(
                            child: _datosAcademicos(_alumno!),
                          ),
                          const SizedBox(width: 18),
                          Expanded(
                            child: _credencial(_alumno!),
                          ),
                        ],
                      )
                    else
                      Column(
                        children: [
                          _datosPersonales(
                            _alumno!,
                          ),
                          const SizedBox(
                            height: 18,
                          ),
                          _datosAcademicos(
                            _alumno!,
                          ),
                          const SizedBox(
                            height: 18,
                          ),
                          _credencial(
                            _alumno!,
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),

      bottomNavigationBar: Container(
        color: azul,
        padding: const EdgeInsets.all(14),
        child: const SafeArea(
          top: false,
          child: Text(
            'SIGCE © 2026 | Sistema Integral de '
                'Gestión y Control Escolar',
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
