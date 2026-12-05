class Alumno {
  final int id;
  final String perfilId;
  final String nombre;
  final String apellidos;
  final String correo;
  final String matricula;
  final String telefono;
  final String carrera;
  final String grupo;
  final int semestre;
  final String turno;
  final String periodo;
  final String? fotoPerfil;
  final String? codigoQr;
  final String? fechaEmision;
  final String? fechaVencimiento;
  final bool credencialActiva;

  const Alumno({
    required this.id,
    required this.perfilId,
    required this.nombre,
    required this.apellidos,
    required this.correo,
    required this.matricula,
    required this.telefono,
    required this.carrera,
    required this.grupo,
    required this.semestre,
    required this.turno,
    required this.periodo,
    this.fotoPerfil,
    this.codigoQr,
    this.fechaEmision,
    this.fechaVencimiento,
    required this.credencialActiva,
  });

  String get nombreCompleto => '$nombre $apellidos';

  factory Alumno.fromJson(Map<String, dynamic> json) {
    return Alumno(
      id: (json['id'] as num).toInt(),
      perfilId: json['perfil_id'] as String,
      nombre: json['nombre'] ?? '',
      apellidos: json['apellidos'] ?? '',
      correo: json['correo'] ?? '',
      matricula: json['matricula'] ?? '',
      telefono: json['telefono'] ?? '',
      carrera: json['carrera'] ?? '',
      grupo: json['grupo'] ?? '',
      semestre: (json['semestre'] as num?)?.toInt() ?? 0,
      turno: json['turno'] ?? '',
      periodo: json['periodo'] ?? '',
      fotoPerfil: json['foto_perfil'],
      codigoQr: json['codigo_qr'],
      fechaEmision: json['fecha_emision'],
      fechaVencimiento: json['fecha_vencimiento'],
      credencialActiva: json['activa'] ?? false,
    );
  }
}