
import 'package:supabase_flutter/supabase_flutter.dart';

class DocenteAdminService {
  final SupabaseClient _supabase =
      Supabase.instance.client;

  // ==========================================
  // POST - REGISTRAR DOCENTE
  // ==========================================

  Future<Map<String, dynamic>> registrarDocente({
    required String nombre,
    required String apellidos,
    required String correo,
    required String password,
    required String numeroEmpleado,
    String? especialidad,
    String? telefono,
  }) async {
    final sesion = _supabase.auth.currentSession;

    if (sesion == null) {
      throw Exception(
        'No existe una sesión activa.',
      );
    }

    try {
      final respuesta =
      await _supabase.functions.invoke(
        'registrar-docente',

        method: HttpMethod.post,

        headers: {
          'Authorization':
          'Bearer ${sesion.accessToken}',
        },

        body: {
          'nombre': nombre.trim(),
          'apellidos': apellidos.trim(),
          'correo': correo.trim().toLowerCase(),
          'password': password,
          'numero_empleado':
          numeroEmpleado.trim().toUpperCase(),
          'especialidad':
          especialidad?.trim() ?? '',
          'telefono':
          telefono?.trim() ?? '',
        },
      );

      final datos = respuesta.data;

      if (respuesta.status == 201 &&
          datos is Map &&
          datos['exitoso'] == true) {
        return Map<String, dynamic>.from(datos);
      }

      if (datos is Map) {
        throw Exception(
          datos['mensaje'] ??
              'No fue posible registrar al docente.',
        );
      }

      throw Exception(
        'Respuesta inesperada del servidor.',
      );

    } on FunctionException catch (e) {
      final detalles = e.details;

      if (detalles is Map) {
        throw Exception(
          detalles['mensaje'] ??
              'Error al registrar al docente.',
        );
      }

      throw Exception(
        'Error del servidor (${e.status}).',
      );
    }
  }

  // ==========================================
  // GET - CONSULTAR DOCENTES
  // ==========================================

  Future<List<Map<String, dynamic>>>
  obtenerDocentes() async {
    final respuesta = await _supabase
        .from('docentes')
        .select('''
          id,
          perfil_id,
          numero_empleado,
          especialidad,
          telefono,
          created_at,
          perfiles (
            id,
            nombre,
            apellidos,
            correo,
            activo
          )
        ''')
        .order('numero_empleado');

    return List<Map<String, dynamic>>.from(
      respuesta,
    );
  }

  // ==========================================
  // BUSCAR DOCENTES
  // ==========================================

  Future<List<Map<String, dynamic>>>
  buscarDocentes(String busqueda) async {
    final docentes = await obtenerDocentes();

    final texto = busqueda.trim().toLowerCase();

    return docentes.where((docente) {
      final perfil = docente['perfiles'];

      if (perfil is! Map) {
        return false;
      }

      final nombre =
      (perfil['nombre'] ?? '').toString();

      final apellidos =
      (perfil['apellidos'] ?? '').toString();

      final correo =
      (perfil['correo'] ?? '').toString();

      final numeroEmpleado =
      (docente['numero_empleado'] ?? '')
          .toString();

      final especialidad =
      (docente['especialidad'] ?? '')
          .toString();

      final nombreCompleto =
      '$nombre $apellidos'.toLowerCase();

      return nombreCompleto.contains(texto) ||
          correo.toLowerCase().contains(texto) ||
          numeroEmpleado.toLowerCase().contains(texto) ||
          especialidad.toLowerCase().contains(texto);
    }).toList();
  }

  // ==========================================
  // ESTADÍSTICAS DE DOCENTES
  // ==========================================

  Future<Map<String, int>>
  obtenerEstadisticas() async {
    final docentes = await obtenerDocentes();

    int activos = 0;
    int inactivos = 0;

    for (final docente in docentes) {
      final perfil = docente['perfiles'];

      if (perfil is Map &&
          perfil['activo'] == true) {
        activos++;
      } else {
        inactivos++;
      }
    }

    return {
      'total': docentes.length,
      'activos': activos,
      'inactivos': inactivos,
    };
  }
}
