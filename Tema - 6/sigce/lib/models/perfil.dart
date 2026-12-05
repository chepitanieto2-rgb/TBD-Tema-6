
class Perfil {
  final String id;
  final int rolId;
  final String nombre;
  final String apellidos;
  final String correo;
  final bool activo;
  final String rol;

  // Constructor
  const Perfil({
    required this.id,
    required this.rolId,
    required this.nombre,
    required this.apellidos,
    required this.correo,
    required this.activo,
    required this.rol,
  });

  // Convertir los datos de Supabase en un objeto Perfil
  factory Perfil.fromJson(Map<String, dynamic> json) {
    final datosRol = json['roles'];

    return Perfil(
      id: json['id'] as String,
      rolId: json['rol_id'] as int,
      nombre: json['nombre'] as String,
      apellidos: json['apellidos'] as String,
      correo: json['correo'] as String,
      activo: json['activo'] as bool,
      rol: datosRol is Map<String, dynamic>
          ? datosRol['nombre'] as String? ?? ''
          : '',
    );
  }

  // Obtener el nombre completo
  String get nombreCompleto => '$nombre $apellidos';

  // Identificar el rol del usuario
  bool get esAdministrador => rol == 'administrador';

  bool get esDocente => rol == 'docente';

  bool get esAlumno => rol == 'alumno';
}
