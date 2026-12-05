
import 'package:supabase_flutter/supabase_flutter.dart';

class RegistroService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // ==========================================
  // CONSULTAR CARRERAS DISPONIBLES
  // ==========================================

  Future<List<Map<String, dynamic>>> obtenerCarreras() async {
    final respuesta = await _supabase
        .from('carreras')
        .select('id, nombre, clave, activo')
        .eq('activo', true)
        .order('nombre');

    return List<Map<String, dynamic>>.from(respuesta);
  }

  // ==========================================
  // CONSULTAR GRUPOS POR CARRERA
  // ==========================================

  Future<List<Map<String, dynamic>>> obtenerGrupos(
      int carreraId,
      ) async {
    final respuesta = await _supabase
        .from('grupos')
        .select(
      'id, carrera_id, nombre, semestre, turno, periodo',
    )
        .eq('carrera_id', carreraId)
        .order('semestre')
        .order('nombre');

    return List<Map<String, dynamic>>.from(respuesta);
  }

  // ==========================================
  // CONSULTAR SEMESTRES DISPONIBLES
  // ==========================================

  Future<List<int>> obtenerSemestres(
      int carreraId,
      ) async {
    final grupos = await obtenerGrupos(carreraId);

    final semestres = grupos
        .map((grupo) => (grupo['semestre'] as num).toInt())
        .toSet()
        .toList();

    semestres.sort();

    return semestres;
  }

  // ==========================================
  // CONSULTAR GRUPOS POR CARRERA Y SEMESTRE
  // ==========================================

  Future<List<Map<String, dynamic>>> obtenerGruposPorSemestre(
      int carreraId,
      int semestre,
      ) async {
    final respuesta = await _supabase
        .from('grupos')
        .select(
      'id, carrera_id, nombre, semestre, turno, periodo',
    )
        .eq('carrera_id', carreraId)
        .eq('semestre', semestre)
        .order('nombre');

    return List<Map<String, dynamic>>.from(respuesta);
  }

  // ==========================================
  // REGISTRO INSTITUCIONAL DEL ALUMNO
  // ==========================================

  Future<Map<String, String>> registrarAlumno({
    required String nombre,
    required String apellidos,
    required String password,
    required String telefono,
    required int grupoId,
  }) async {
    final nombreLimpio = nombre.trim();
    final apellidosLimpios = apellidos.trim();
    final telefonoLimpio = telefono.trim();

    // Comprobar que no exista una sesión activa

    if (_supabase.auth.currentSession != null) {
      throw Exception(
        'Cierra la sesión antes de registrar otra cuenta.',
      );
    }

    // Validar campos obligatorios

    if (nombreLimpio.isEmpty ||
        apellidosLimpios.isEmpty ||
        password.isEmpty ||
        grupoId <= 0) {
      throw Exception(
        'Completa los campos obligatorios.',
      );
    }

    // Validar contraseña

    if (password.length < 8) {
      throw Exception(
        'La contraseña debe contener al menos 8 caracteres.',
      );
    }

    // Validar teléfono

    if (telefonoLimpio.isNotEmpty &&
        !RegExp(r'^[0-9]{10}$').hasMatch(telefonoLimpio)) {
      throw Exception(
        'El teléfono debe contener 10 dígitos.',
      );
    }

    // ==========================================
    // EJECUTAR EDGE FUNCTION DE SUPABASE
    // ==========================================

    final respuesta = await _supabase.functions.invoke(
      'registro-institucional',
      body: {
        'nombre': nombreLimpio,
        'apellidos': apellidosLimpios,
        'password': password,
        'telefono': telefonoLimpio,
        'grupo_id': grupoId,
      },
    );

    final datos = respuesta.data;

    // Validar respuesta del servidor

    if (respuesta.status != 201 ||
        datos is! Map ||
        datos['success'] != true ||
        datos['matricula'] == null ||
        datos['correo'] == null) {
      throw Exception(
        'No se pudo confirmar el registro.',
      );
    }

    // Devolver matrícula y correo institucional

    return {
      'matricula': datos['matricula'].toString(),
      'correo': datos['correo'].toString(),
    };
  }
}
