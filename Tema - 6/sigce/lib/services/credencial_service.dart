
import 'package:supabase_flutter/supabase_flutter.dart';

class CredencialService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // ==========================================
  // CONSULTAR ALUMNOS Y SUS CREDENCIALES
  // ==========================================

  Future<List<Map<String, dynamic>>> obtenerAlumnos() async {
    final respuesta = await _supabase
        .from('alumnos')
        .select('''
          id,
          perfil_id,
          matricula,
          telefono,
          perfiles (
            id,
            nombre,
            apellidos,
            correo,
            activo,
            foto_perfil
          ),
          grupos (
            id,
            nombre,
            semestre,
            turno,
            periodo,
            carreras (
              id,
              nombre
            )
          ),
          credenciales (
            id,
            alumno_id,
            codigo_qr,
            fecha_emision,
            fecha_vencimiento,
            activa
          )
        ''')
        .order('matricula');

    return List<Map<String, dynamic>>.from(respuesta);
  }

  // ==========================================
  // OBTENER CREDENCIAL DE UN ESTUDIANTE
  // ==========================================

  Future<Map<String, dynamic>?> obtenerCredencial(
      int alumnoId,
      ) async {
    final respuesta = await _supabase
        .from('credenciales')
        .select()
        .eq('alumno_id', alumnoId)
        .maybeSingle();

    return respuesta;
  }

  // ==========================================
  // GENERAR CREDENCIAL DIGITAL
  // ==========================================

  Future<int> generarCredencial({
    required int alumnoId,
    required DateTime fechaVencimiento,
  }) async {
    if (alumnoId <= 0) {
      throw Exception(
        'El estudiante seleccionado no es válido.',
      );
    }

    final fecha = formatearFecha(fechaVencimiento);

    final respuesta = await _supabase.rpc(
      'sigce_generar_credencial',
      params: {
        'p_alumno_id': alumnoId,
        'p_fecha_vencimiento': fecha,
      },
    );

    if (respuesta is num) {
      return respuesta.toInt();
    }

    final id = int.tryParse(respuesta.toString());

    if (id == null) {
      throw Exception(
        'No se pudo confirmar la generación de la credencial.',
      );
    }

    return id;
  }

  // ==========================================
  // CAMBIAR ESTADO DE LA CREDENCIAL
  // ==========================================

  Future<void> cambiarEstadoCredencial({
    required int credencialId,
    required bool activa,
  }) async {
    if (credencialId <= 0) {
      throw Exception(
        'La credencial seleccionada no es válida.',
      );
    }

    await _supabase.rpc(
      'sigce_cambiar_estado_credencial',
      params: {
        'p_credencial_id': credencialId,
        'p_activa': activa,
      },
    );
  }

  // ==========================================
  // DESACTIVAR CREDENCIAL
  // ==========================================

  Future<void> desactivarCredencial(
      int credencialId,
      ) async {
    await cambiarEstadoCredencial(
      credencialId: credencialId,
      activa: false,
    );
  }

  // ==========================================
  // REACTIVAR CREDENCIAL
  // ==========================================

  Future<void> reactivarCredencial(
      int credencialId,
      ) async {
    await cambiarEstadoCredencial(
      credencialId: credencialId,
      activa: true,
    );
  }

  // ==========================================
  // OBTENER FOTOGRAFÍA DEL ESTUDIANTE
  // ==========================================

  Future<String?> obtenerUrlFotografia(
      String? ruta,
      ) async {
    if (ruta == null || ruta.trim().isEmpty) {
      return null;
    }

    return await _supabase.storage
        .from('fotos-perfil')
        .createSignedUrl(
      ruta.trim(),
      300,
    );
  }

  // ==========================================
  // EXTRAER CREDENCIAL DEL ESTUDIANTE
  // ==========================================

  Map<String, dynamic>? extraerCredencial(
      Map<String, dynamic> alumno,
      ) {
    final datos = alumno['credenciales'];

    if (datos is List && datos.isNotEmpty) {
      return Map<String, dynamic>.from(datos.first);
    }

    if (datos is Map) {
      return Map<String, dynamic>.from(datos);
    }

    return null;
  }

  // ==========================================
  // DETERMINAR ESTADO DE LA CREDENCIAL
  // ==========================================

  String obtenerEstadoCredencial(
      Map<String, dynamic> alumno,
      ) {
    final credencial = extraerCredencial(alumno);

    if (credencial == null) {
      return 'Sin generar';
    }

    final fechaVencimiento = DateTime.tryParse(
      credencial['fecha_vencimiento']?.toString() ?? '',
    );

    final ahora = DateTime.now();

    final hoy = DateTime(
      ahora.year,
      ahora.month,
      ahora.day,
    );

    if (fechaVencimiento == null ||
        fechaVencimiento.isBefore(hoy)) {
      return 'Vencida';
    }

    final perfil = alumno['perfiles'];

    if (perfil is! Map || perfil['activo'] != true) {
      return 'Inactiva';
    }

    if (credencial['activa'] != true) {
      return 'Inactiva';
    }

    return 'Activa';
  }

  // ==========================================
  // BUSCAR ESTUDIANTES
  // ==========================================

  Future<List<Map<String, dynamic>>> buscarAlumnos(
      String busqueda,
      ) async {
    final alumnos = await obtenerAlumnos();

    final texto = busqueda.trim().toLowerCase();

    return alumnos.where((alumno) {
      final perfil = alumno['perfiles'] ?? {};

      final nombre =
      (perfil['nombre'] ?? '').toString();

      final apellidos =
      (perfil['apellidos'] ?? '').toString();

      final matricula =
      (alumno['matricula'] ?? '').toString();

      final nombreCompleto =
      '$nombre $apellidos'.toLowerCase();

      return nombreCompleto.contains(texto) ||
          matricula.toLowerCase().contains(texto);
    }).toList();
  }

  // ==========================================
  // ESTADÍSTICAS DE CREDENCIALES
  // ==========================================

  Future<Map<String, int>> obtenerEstadisticas() async {
    final alumnos = await obtenerAlumnos();

    int activas = 0;
    int inactivas = 0;
    int vencidas = 0;
    int sinGenerar = 0;

    for (final alumno in alumnos) {
      final estado = obtenerEstadoCredencial(alumno);

      switch (estado) {
        case 'Activa':
          activas++;
          break;

        case 'Inactiva':
          inactivas++;
          break;

        case 'Vencida':
          vencidas++;
          break;

        default:
          sinGenerar++;
      }
    }

    return {
      'alumnos': alumnos.length,
      'generadas': alumnos.length - sinGenerar,
      'activas': activas,
      'inactivas': inactivas,
      'vencidas': vencidas,
      'sin_generar': sinGenerar,
    };
  }

  // ==========================================
  // FORMATEAR FECHA PARA SUPABASE
  // ==========================================

  String formatearFecha(DateTime fecha) {
    final anio = fecha.year.toString();

    final mes = fecha.month
        .toString()
        .padLeft(2, '0');

    final dia = fecha.day
        .toString()
        .padLeft(2, '0');

    return '$anio-$mes-$dia';
  }

  // ==========================================
  // FORMATEAR FECHA PARA LA INTERFAZ
  // ==========================================

  String mostrarFecha(dynamic valor) {
    if (valor == null) {
      return 'Sin fecha';
    }

    final fecha = DateTime.tryParse(
      valor.toString(),
    );

    if (fecha == null) {
      return 'Fecha no válida';
    }

    final dia = fecha.day
        .toString()
        .padLeft(2, '0');

    final mes = fecha.month
        .toString()
        .padLeft(2, '0');

    return '$dia/$mes/${fecha.year}';
  }
}
