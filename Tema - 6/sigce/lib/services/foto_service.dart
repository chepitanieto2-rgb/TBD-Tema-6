import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mime/mime.dart';

class FotoService {
  final SupabaseClient _supabase = Supabase.instance.client;
  final ImagePicker _picker = ImagePicker();

  static const String _bucket = 'fotos-perfil';

  // Seleccionar una fotografía desde la galería.
  Future<XFile?> seleccionarFoto() async {
    return await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 85,
    );
  }

  // Capturar una fotografía mediante la cámara.
  Future<XFile?> tomarFoto() async {
    return await _picker.pickImage(
      source: ImageSource.camera,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 85,
      preferredCameraDevice: CameraDevice.front,
    );
  }

  // Subir la fotografía a Supabase Storage.
  Future<String> subirFoto(XFile archivo) async {
    final usuario = _supabase.auth.currentUser;

    if (usuario == null) {
      throw Exception('No existe una sesión activa.');
    }

    final bytes = await archivo.readAsBytes();

    // Validar el tamaño máximo de 5 MB.
    if (bytes.length > 5 * 1024 * 1024) {
      throw Exception('La imagen no debe superar los 5 MB.');
    }


// Identificar el formato mediante el contenido del archivo.
    final tipoMime = lookupMimeType(
      '',
      headerBytes: bytes,
    );

    const formatosPermitidos = {
      'image/jpeg': 'jpeg',
      'image/png': 'png',
      'image/webp': 'webp',
    };

    final extension = formatosPermitidos[tipoMime];

    if (tipoMime == null || extension == null) {
      throw Exception('Formato de imagen no permitido.');
    }

    // Cada usuario tendrá su propia carpeta.
    final ruta = '${usuario.id}/perfil.$extension';

    await _supabase.storage.from(_bucket).uploadBinary(
      ruta,
      bytes,
      fileOptions: FileOptions(
        contentType: tipoMime,
        upsert: true,
      ),
    );

    // Guardar la ruta de la fotografía en el perfil.
    await _supabase
        .from('perfiles')
        .update({'foto_perfil': ruta})
        .eq('id', usuario.id);

    return ruta;
  }

  // Obtener una URL temporal para visualizar la fotografía.
  Future<String> obtenerUrlFoto(String ruta) async {
    return await _supabase.storage
        .from(_bucket)
        .createSignedUrl(ruta, 3600);
  }
}