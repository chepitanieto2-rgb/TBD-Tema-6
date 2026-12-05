
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  static const Color azulInstitucional = Color(0xFF105487);

  CameraController? _controller;

  XFile? _fotografia;
  Uint8List? _imagenCapturada;

  bool _cargando = true;
  bool _capturando = false;

  String? _mensajeError;

  @override
  void initState() {
    super.initState();
    _inicializarCamara();
  }

  // Inicializar la cámara del dispositivo
  Future<void> _inicializarCamara() async {
    CameraController? nuevoController;

    try {
      final camaras = await availableCameras();

      if (!mounted) return;

      if (camaras.isEmpty) {
        setState(() {
          _mensajeError = 'No se encontró una cámara disponible.';
          _cargando = false;
        });
        return;
      }

      // Seleccionar preferentemente la cámara frontal
      final camara = camaras.firstWhere(
            (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => camaras.first,
      );

      nuevoController = CameraController(
        camara,
        ResolutionPreset.medium,
        enableAudio: false,
      );

      await nuevoController.initialize();

      if (!mounted) {
        await nuevoController.dispose();
        return;
      }

      setState(() {
        _controller = nuevoController;
        _cargando = false;
      });

    } catch (_) {
      await nuevoController?.dispose();

      if (!mounted) return;

      setState(() {
        _mensajeError =
        'No fue posible acceder a la cámara. '
            'Verifica los permisos del navegador.';
        _cargando = false;
      });
    }
  }

  // Capturar fotografía
  Future<void> _capturarFotografia() async {
    final controller = _controller;

    if (controller == null ||
        !controller.value.isInitialized ||
        _capturando) {
      return;
    }

    setState(() {
      _capturando = true;
    });

    try {
      final fotografia = await controller.takePicture();
      final bytes = await fotografia.readAsBytes();

      if (!mounted) return;

      setState(() {
        _fotografia = fotografia;
        _imagenCapturada = bytes;
      });

    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No fue posible capturar la fotografía.'),
          backgroundColor: Colors.red,
        ),
      );

    } finally {
      if (mounted) {
        setState(() {
          _capturando = false;
        });
      }
    }
  }


// Repetir la captura
  Future<void> _repetirFotografia() async {
    if (_cargando || _capturando) return;

    final controllerAnterior = _controller;

    setState(() {
      _fotografia = null;
      _imagenCapturada = null;
      _controller = null;
      _mensajeError = null;
      _cargando = true;
    });

    try {
      // Liberar el controlador anterior.
      await controllerAnterior?.dispose();

      if (!mounted) return;

      // Inicializar nuevamente la cámara.
      await _inicializarCamara();

    } catch (_) {
      if (!mounted) return;

      setState(() {
        _cargando = false;
        _mensajeError =
        'No fue posible reiniciar la cámara.';
      });
    }
  }


  // Devolver la fotografía al módulo del estudiante
  void _confirmarFotografia() {
    if (_fotografia != null) {
      Navigator.of(context).pop(_fotografia);
    }
  }

  // Liberar los recursos de la cámara
  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Widget _contenidoCamara() {
    if (_cargando) {
      return const Center(
        child: CircularProgressIndicator(
          color: azulInstitucional,
        ),
      );
    }

    if (_mensajeError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.no_photography_outlined,
                size: 60,
                color: Colors.white,
              ),
              const SizedBox(height: 16),
              Text(
                _mensajeError!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_imagenCapturada != null) {
      return Image.memory(
        _imagenCapturada!,
        fit: BoxFit.contain,
      );
    }

    if (_controller != null &&
        _controller!.value.isInitialized) {
      return Center(
        child: CameraPreview(_controller!),
      );
    }

    return const SizedBox.shrink();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),

      appBar: AppBar(
        backgroundColor: azulInstitucional,
        foregroundColor: Colors.white,
        title: const Text('SIGCE | Captura fotográfica'),
      ),

      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),

          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 650,
            ),

            child: Column(
              children: [
                Text(
                  _fotografia == null
                      ? 'Tomar fotografía'
                      : 'Confirmar fotografía',
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: azulInstitucional,
                  ),
                ),

                const SizedBox(height: 10),

                Text(
                  _fotografia == null
                      ? 'Coloca el objeto de prueba frente a la cámara.'
                      : 'Verifica la imagen antes de continuar.',
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 24),

                Container(
                  width: double.infinity,
                  height: 340,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: _contenidoCamara(),
                ),

                const SizedBox(height: 24),

                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 12,
                  runSpacing: 12,

                  children: [
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(context).pop();
                      },
                      icon: const Icon(Icons.close),
                      label: const Text('Cancelar'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: azulInstitucional,
                      ),
                    ),

                    if (_fotografia == null)
                      ElevatedButton.icon(
                        onPressed: _cargando ||
                            _capturando ||
                            _mensajeError != null
                            ? null
                            : _capturarFotografia,
                        icon: const Icon(Icons.camera_alt),
                        label: Text(
                          _capturando
                              ? 'Capturando...'
                              : 'Capturar fotografía',
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: azulInstitucional,
                          foregroundColor: Colors.white,
                        ),
                      ),

                    if (_fotografia != null) ...[
                      OutlinedButton.icon(
                        onPressed: _repetirFotografia,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Repetir'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: azulInstitucional,
                        ),
                      ),

                      ElevatedButton.icon(
                        onPressed: _confirmarFotografia,
                        icon: const Icon(Icons.check),
                        label: const Text('Usar fotografía'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: azulInstitucional,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),

      bottomNavigationBar: Container(
        color: azulInstitucional,
        padding: const EdgeInsets.all(14),
        child: const Text(
          'SIGCE © 2026 | Sistema Integral de Gestión y Control Escolar',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}
