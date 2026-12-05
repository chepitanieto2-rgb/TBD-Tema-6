
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/perfil.dart';

class AuthService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // Obtener el usuario autenticado actualmente
  User? get usuarioActual => _supabase.auth.currentUser;

  // Iniciar sesión
  Future<Perfil> iniciarSesion({
    required String correo,
    required String password,
  }) async {
    final respuesta = await _supabase.auth.signInWithPassword(
      email: correo.trim(),
      password: password,
    );

    final usuario = respuesta.user;

    if (usuario == null) {
      throw Exception('No se pudo iniciar sesión.');
    }

    try {
      final perfil = await obtenerPerfil(usuario.id);

      if (!perfil.activo) {
        throw Exception('La cuenta se encuentra desactivada.');
      }

      if (!perfil.esAdministrador &&
          !perfil.esDocente &&
          !perfil.esAlumno) {
        throw Exception('El usuario no tiene un rol válido.');
      }

      return perfil;
    } catch (_) {
      await cerrarSesion();
      rethrow;
    }
  }

  // Consultar el perfil y rol del usuario
  Future<Perfil> obtenerPerfil(String usuarioId) async {
    final datos = await _supabase
        .from('perfiles')
        .select('''
          id,
          rol_id,
          nombre,
          apellidos,
          correo,
          activo,
          roles(nombre)
        ''')
        .eq('id', usuarioId)
        .maybeSingle();

    if (datos == null) {
      throw Exception('No se encontró el perfil del usuario.');
    }

    return Perfil.fromJson(datos);
  }

  // Cerrar sesión
  Future<void> cerrarSesion() async {
    await _supabase.auth.signOut();
  }

  // Verificar si existe una sesión activa
  bool get sesionActiva =>
      _supabase.auth.currentSession != null;

  // Escuchar los cambios de autenticación
  Stream<AuthState> get cambiosAutenticacion =>
      _supabase.auth.onAuthStateChange;
}
