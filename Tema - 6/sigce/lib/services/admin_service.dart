
import 'package:supabase_flutter/supabase_flutter.dart';

class AdminService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // ==========================================
  // CONSULTAR ALUMNOS REGISTRADOS
  // ==========================================

  Future<List<Map<String, dynamic>>> obtenerAlumnos() async {
    final respuesta = await _supabase
        .from('alumnos')
        .select('''
          id,
          perfil_id,
          grupo_id,
          matricula,
          telefono,
          created_at,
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
            carrera_id,
            nombre,
            semestre,
            turno,
            periodo,
            carreras (
              id,
              nombre
            )
          )
        ''')
        .order('matricula');

    return List<Map<String, dynamic>>.from(respuesta);
  }

  // ==========================================
  // CONSULTAR ALUMNO POR ID
  // ==========================================

  Future<Map<String, dynamic>> obtenerAlumnoPorId(
      int alumnoId,
      ) async {
    final respuesta = await _supabase
        .from('alumnos')
        .select('''
          id,
          perfil_id,
          grupo_id,
          matricula,
          telefono,
          created_at,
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
            carrera_id,
            nombre,
            semestre,
            turno,
            periodo,
            carreras (
              id,
              nombre
            )
          )
        ''')
        .eq('id', alumnoId)
        .single();

    return Map<String, dynamic>.from(respuesta);
  }

  // ==========================================
  // BUSCAR ALUMNOS
  // ==========================================

  Future<List<Map<String, dynamic>>> buscarAlumnos(
      String busqueda,
      ) async {
    final alumnos = await obtenerAlumnos();
    final texto = busqueda.trim().toLowerCase();

    return alumnos.where((alumno) {
      final perfil = alumno['perfiles'] ?? {};

      final nombre =
      (perfil['nombre'] ?? '').toString().toLowerCase();

      final apellidos =
      (perfil['apellidos'] ?? '').toString().toLowerCase();

      final matricula =
      (alumno['matricula'] ?? '').toString().toLowerCase();

      final correo =
      (perfil['correo'] ?? '').toString().toLowerCase();

      final nombreCompleto = '$nombre $apellidos';

      return nombreCompleto.contains(texto) ||
          matricula.contains(texto) ||
          correo.contains(texto);
    }).toList();
  }

  // ==========================================
  // EDITAR ESTUDIANTE
  // ==========================================

  Future<void> editarAlumno({
    required int alumnoId,
    required String nombre,
    required String apellidos,
    required String telefono,
    required int grupoId,
  }) async {
    final nombreLimpio = nombre.trim();
    final apellidosLimpios = apellidos.trim();
    final telefonoLimpio = telefono.trim();

    if (alumnoId <= 0 || grupoId <= 0) {
      throw Exception(
        'El alumno o grupo seleccionado no es válido.',
      );
    }

    if (nombreLimpio.isEmpty ||
        apellidosLimpios.isEmpty) {
      throw Exception(
        'El nombre y los apellidos son obligatorios.',
      );
    }

    if (telefonoLimpio.isNotEmpty &&
        !RegExp(r'^[0-9]{10}$')
            .hasMatch(telefonoLimpio)) {
      throw Exception(
        'El teléfono debe contener 10 dígitos.',
      );
    }

    await _supabase.rpc(
      'sigce_editar_alumno',
      params: {
        'p_alumno_id': alumnoId,
        'p_nombre': nombreLimpio,
        'p_apellidos': apellidosLimpios,
        'p_telefono': telefonoLimpio,
        'p_grupo_id': grupoId,
      },
    );
  }

  // ==========================================
  // DAR DE BAJA ESTUDIANTE
  // ==========================================

  Future<void> eliminarAlumno(int alumnoId) async {
    if (alumnoId <= 0) {
      throw Exception('El alumno no es válido.');
    }

    await _supabase.rpc(
      'sigce_baja_alumno',
      params: {
        'p_alumno_id': alumnoId,
      },
    );
  }

  // ==========================================
  // REACTIVAR ESTUDIANTE
  // ==========================================

  Future<void> reactivarAlumno(int alumnoId) async {
    if (alumnoId <= 0) {
      throw Exception('El alumno no es válido.');
    }

    await _supabase.rpc(
      'sigce_reactivar_alumno',
      params: {
        'p_alumno_id': alumnoId,
      },
    );
  }

  // ==========================================
  // VALIDAR ELIMINACIÓN DEFINITIVA
  // ==========================================

  Future<String> validarEliminacionAlumno(
      int alumnoId,
      ) async {
    if (alumnoId <= 0) {
      throw Exception('El alumno no es válido.');
    }

    final respuesta = await _supabase.rpc(
      'sigce_validar_eliminacion_alumno',
      params: {
        'p_alumno_id': alumnoId,
      },
    );

    if (respuesta is! String ||
        !RegExp(
          r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-'
          r'[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-'
          r'[0-9a-fA-F]{12}$',
        ).hasMatch(respuesta)) {
      throw Exception(
        'No se obtuvo un identificador de perfil válido.',
      );
    }

    return respuesta;
  }

  // ==========================================
  // ELIMINAR ESTUDIANTE DEFINITIVAMENTE
  // ==========================================

  Future<void> eliminarAlumnoDefinitivamente(
      int alumnoId,
      ) async {
    if (alumnoId <= 0) {
      throw Exception('El alumno no es válido.');
    }

    // 1. Validar permisos y condiciones en Supabase.

    final perfilId = await validarEliminacionAlumno(
      alumnoId,
    );

    // 2. Consultar los datos del estudiante.

    final alumno = await obtenerAlumnoPorId(alumnoId);

    if (alumno['perfil_id']?.toString() != perfilId) {
      throw Exception(
        'El perfil del estudiante no coincide.',
      );
    }

    final perfil = alumno['perfiles'];

    if (perfil is! Map || perfil['activo'] != false) {
      throw Exception(
        'Primero debes dar de baja al estudiante.',
      );
    }

    // 3. Obtener el almacenamiento privado.

    final storage = _supabase.storage.from(
      'fotos-perfil',
    );

    final rutaFoto =
        perfil['foto_perfil']?.toString().trim() ?? '';

    // Verificar que la fotografía corresponda al perfil.

    if (rutaFoto.isNotEmpty &&
        !rutaFoto.startsWith('$perfilId/')) {
      throw Exception(
        'La ruta de la fotografía no corresponde '
            'al estudiante.',
      );
    }

    // 4. Consultar los archivos del estudiante.

    final archivos = await storage.list(
      path: perfilId,
      searchOptions: const SearchOptions(
        limit: 100,
        offset: 0,
      ),
    );

    final rutas = <String>{};

    for (final archivo in archivos) {
      // No eliminar carpetas desconocidas automáticamente.

      if (archivo.id == null) {
        throw Exception(
          'El estudiante tiene carpetas adicionales '
              'que requieren revisión.',
        );
      }

      rutas.add('$perfilId/${archivo.name}');
    }

    if (archivos.length >= 100) {
      throw Exception(
        'Existen demasiados archivos. '
            'Se requiere una revisión administrativa.',
      );
    }

    // 5. Validar nuevamente antes de borrar archivos.

    await validarEliminacionAlumno(alumnoId);

    bool archivosEliminados = false;

    try {
      // 6. Eliminar archivos mediante la API de Storage.

      if (rutas.isNotEmpty) {
        archivosEliminados = true;

        await storage.remove(rutas.toList());
      }

      // 7. Comprobar que no existan archivos pendientes.

      final restantes = await storage.list(
        path: perfilId,
        searchOptions: const SearchOptions(
          limit: 100,
          offset: 0,
        ),
      );

      if (restantes.isNotEmpty) {
        throw Exception(
          'Todavía existen archivos del estudiante.',
        );
      }

      // 8. Ejecutar la eliminación definitiva.
      // Supabase vuelve a comprobar todas las condiciones.

      await _supabase.rpc(
        'sigce_eliminar_alumno_definitivamente',
        params: {
          'p_alumno_id': alumnoId,
        },
      );
    } catch (e) {
      if (archivosEliminados) {
        throw Exception(
          'La eliminación definitiva no pudo confirmarse. '
              'Es posible que algunos archivos hayan sido '
              'eliminados. Actualiza el listado y verifica '
              'el estado del estudiante antes de reintentar. '
              'Detalle: $e',
        );
      }

      rethrow;
    }
  }

  // ==========================================
  // CONSULTAR FOTOGRAFÍA PRIVADA
  // ==========================================

  Future<String?> obtenerUrlFotografia(
      String? ruta,
      ) async {
    if (ruta == null || ruta.trim().isEmpty) {
      return null;
    }

    final rutaLimpia = ruta.trim();

    return await _supabase.storage
        .from('fotos-perfil')
        .createSignedUrl(
      rutaLimpia,
      300,
    );
  }

  // ==========================================
  // CONSULTAR DOCENTES
  // ==========================================

  Future<List<Map<String, dynamic>>> obtenerDocentes() async {
    final respuesta = await _supabase
        .from('docentes')
        .select('''
          *,
          perfiles (
            nombre,
            apellidos,
            correo,
            activo
          )
        ''');

    return List<Map<String, dynamic>>.from(respuesta);
  }

  // ==========================================
  // CONSULTAR CARRERAS
  // ==========================================

  Future<List<Map<String, dynamic>>> obtenerCarreras() async {
    final respuesta = await _supabase
        .from('carreras')
        .select()
        .order('nombre');

    return List<Map<String, dynamic>>.from(respuesta);
  }

  // ==========================================
  // CONSULTAR CARRERAS ACTIVAS
  // ==========================================

  Future<List<Map<String, dynamic>>>
  obtenerCarrerasActivas() async {
    final respuesta = await _supabase
        .from('carreras')
        .select('id, nombre, clave, activo')
        .eq('activo', true)
        .order('nombre');

    return List<Map<String, dynamic>>.from(respuesta);
  }

  // ==========================================
  // CONSULTAR TODOS LOS GRUPOS
  // ==========================================

  Future<List<Map<String, dynamic>>> obtenerGrupos() async {
    final respuesta = await _supabase
        .from('grupos')
        .select('''
          *,
          carreras (
            nombre
          )
        ''')
        .order('nombre');

    return List<Map<String, dynamic>>.from(respuesta);
  }

  // ==========================================
  // CONSULTAR GRUPOS POR CARRERA
  // ==========================================

  Future<List<Map<String, dynamic>>>
  obtenerGruposPorCarrera(int carreraId) async {
    final respuesta = await _supabase
        .from('grupos')
        .select('''
          id,
          carrera_id,
          nombre,
          semestre,
          turno,
          periodo
        ''')
        .eq('carrera_id', carreraId)
        .order('semestre')
        .order('nombre');

    return List<Map<String, dynamic>>.from(respuesta);
  }

  // ==========================================
  // CONSULTAR SEMESTRES POR CARRERA
  // ==========================================

  Future<List<int>> obtenerSemestres(
      int carreraId,
      ) async {
    final grupos =
    await obtenerGruposPorCarrera(carreraId);

    final semestres = grupos
        .map((grupo) =>
        (grupo['semestre'] as num).toInt())
        .toSet()
        .toList();

    semestres.sort();

    return semestres;
  }

  // ==========================================
  // CONSULTAR GRUPOS POR SEMESTRE
  // ==========================================

  Future<List<Map<String, dynamic>>>
  obtenerGruposPorSemestre(
      int carreraId,
      int semestre,
      ) async {
    final respuesta = await _supabase
        .from('grupos')
        .select('''
          id,
          carrera_id,
          nombre,
          semestre,
          turno,
          periodo
        ''')
        .eq('carrera_id', carreraId)
        .eq('semestre', semestre)
        .order('nombre');

    return List<Map<String, dynamic>>.from(respuesta);
  }

  // ==========================================
  // CONSULTAR CREDENCIALES
  // ==========================================

  Future<List<Map<String, dynamic>>>
  obtenerCredenciales() async {
    final respuesta = await _supabase
        .from('credenciales')
        .select('''
          *,
          alumnos (
            matricula,
            perfiles (
              nombre,
              apellidos
            )
          )
        ''')
        .order('id');

    return List<Map<String, dynamic>>.from(respuesta);
  }

  // ==========================================
  // ESTADÍSTICAS DEL PANEL ADMINISTRATIVO
  // ==========================================

  Future<Map<String, int>> obtenerEstadisticas() async {
    final resultados = await Future.wait([
      _supabase.from('alumnos').count(),
      _supabase.from('docentes').count(),
      _supabase.from('carreras').count(),
      _supabase.from('grupos').count(),
      _supabase.from('credenciales').count(),
      _supabase.from('asistencias').count(),
    ]);

    return {
      'alumnos': resultados[0],
      'docentes': resultados[1],
      'carreras': resultados[2],
      'grupos': resultados[3],
      'credenciales': resultados[4],
      'asistencias': resultados[5],
    };
  }
}
