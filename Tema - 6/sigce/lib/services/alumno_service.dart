import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/alumno.dart';

class AlumnoService {
  final SupabaseClient _supabase = Supabase.instance.client;

  Future<Alumno> obtenerAlumnoActual() async {
    // 1. Obtener el usuario autenticado.
    final usuario = _supabase.auth.currentUser;

    if (usuario == null) {
      throw Exception('No existe una sesión activa.');
    }

    // 2. Consultar los datos personales.
    final perfil = await _supabase
        .from('perfiles')
        .select()
        .eq('id', usuario.id)
        .single();

    // 3. Consultar los datos del alumno.
    final alumno = await _supabase
        .from('alumnos')
        .select()
        .eq('perfil_id', usuario.id)
        .single();

    // 4. Consultar el grupo del alumno.
    final grupo = await _supabase
        .from('grupos')
        .select()
        .eq('id', alumno['grupo_id'])
        .single();

    // 5. Consultar la carrera.
    final carrera = await _supabase
        .from('carreras')
        .select()
        .eq('id', grupo['carrera_id'])
        .single();

    // 6. Consultar la credencial digital.
    final credencial = await _supabase
        .from('credenciales')
        .select()
        .eq('alumno_id', alumno['id'])
        .maybeSingle();

    // 7. Integrar la información en el modelo Alumno.
    return Alumno.fromJson({
      'id': alumno['id'],
      'perfil_id': perfil['id'],
      'nombre': perfil['nombre'],
      'apellidos': perfil['apellidos'],
      'correo': perfil['correo'],
      'matricula': alumno['matricula'],
      'telefono': alumno['telefono'],
      'carrera': carrera['nombre'],
      'grupo': grupo['nombre'],
      'semestre': grupo['semestre'],
      'turno': grupo['turno'],
      'periodo': grupo['periodo'],
      'foto_perfil': perfil['foto_perfil'],
      'codigo_qr': credencial?['codigo_qr'],
      'fecha_emision': credencial?['fecha_emision'],
      'fecha_vencimiento': credencial?['fecha_vencimiento'],
      'activa': credencial?['activa'] ?? false,
    });
  }
}