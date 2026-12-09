import 'dart:io';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';
import 'pantalla_qr.dart';
import 'permisos_helper.dart';

void main() => runApp(const MiApp());

class MiApp extends StatelessWidget {
  const MiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Gestión de permisos',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0E7C6B)),
        scaffoldBackgroundColor: const Color(0xFFF4F7F9),
      ),
      home: const PantallaPermisos(),
    );
  }
}

class PantallaPermisos extends StatefulWidget {
  const PantallaPermisos({super.key});

  @override
  State<PantallaPermisos> createState() => _PantallaPermisosState();
}

class _PantallaPermisosState extends State<PantallaPermisos>
    with WidgetsBindingObserver {
  final _grabadora = AudioRecorder();

  Map<Permission, PermissionStatus> _estados = {};
  final Set<Permission> _rechazados = {};

  String? _qr;
  String? _ubicacion;
  bool _cargandoGps = false;
  bool _grabando = false;
  String? _notaVoz;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _cargarEstados();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _grabadora.dispose();
    super.dispose();
  }

  // Al volver de Ajustes se refresca el estado de los permisos
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _cargarEstados();
  }

  Future<void> _cargarEstados() async {
    final nuevos = {
      Permission.camera: await Permission.camera.status,
      Permission.location: await Permission.location.status,
      Permission.microphone: await Permission.microphone.status,
    };
    if (mounted) setState(() => _estados = nuevos);
  }

  void _marcar(Permission p, bool ok) {
    setState(() => ok ? _rechazados.remove(p) : _rechazados.add(p));
  }

  // ---------- CÁMARA ----------
  Future<void> _escanearQR() async {
    final ok = await PermisosHelper.pedirPermiso(
      context: context,
      permiso: Permission.camera,
      titulo: 'Acceso a Cámara',
      explicacion: 'Necesitamos la cámara para escanear tu código QR.',
    );
    _marcar(Permission.camera, ok);
    await _cargarEstados();
    if (!ok || !mounted) return;

    final codigo = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const PantallaQR()),
    );
    if (codigo != null) setState(() => _qr = codigo);
  }

  // ---------- GPS ----------
  Future<void> _obtenerUbicacion() async {
    final ok = await PermisosHelper.pedirPermiso(
      context: context,
      permiso: Permission.location,
      titulo: 'Acceso a Ubicación',
      explicacion: 'Necesitamos tu ubicación para geolocalizar el reporte.',
    );
    _marcar(Permission.location, ok);
    await _cargarEstados();
    if (!ok || !mounted) return;

    if (!await Geolocator.isLocationServiceEnabled()) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Activa el GPS de tu celular.')),
        );
      }
      return;
    }

    setState(() => _cargandoGps = true);
    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
      setState(() => _ubicacion =
          'Lat: ${pos.latitude.toStringAsFixed(5)}\n'
          'Lng: ${pos.longitude.toStringAsFixed(5)}\n'
          'Precisión: ±${pos.accuracy.toStringAsFixed(0)} m');
    } catch (_) {
      setState(() => _ubicacion = 'No se pudo obtener la ubicación. Intenta de nuevo.');
    } finally {
      if (mounted) setState(() => _cargandoGps = false);
    }
  }

  // ---------- MICRÓFONO ----------
  Future<void> _alternarGrabacion() async {
    if (_grabando) {
      final ruta = await _grabadora.stop();
      if (ruta != null) {
        final kb = (await File(ruta).length()) / 1024;
        setState(() => _notaVoz = 'Nota guardada (${kb.toStringAsFixed(1)} KB)');
      }
      setState(() => _grabando = false);
      return;
    }

    final ok = await PermisosHelper.pedirPermiso(
      context: context,
      permiso: Permission.microphone,
      titulo: 'Acceso a Micrófono',
      explicacion: 'Necesitamos el micrófono para dictar tus observaciones.',
    );
    _marcar(Permission.microphone, ok);
    await _cargarEstados();
    if (!ok) return;

    final dir = await getTemporaryDirectory();
    final ruta = '${dir.path}/nota_${DateTime.now().millisecondsSinceEpoch}.m4a';
    await _grabadora.start(const RecordConfig(), path: ruta);
    setState(() {
      _grabando = true;
      _notaVoz = null;
    });
  }

  // ---------- UI ----------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestión de permisos'),
        centerTitle: true,
        backgroundColor: Colors.transparent,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          TarjetaPermiso(
            icono: Icons.qr_code_scanner,
            titulo: 'Cámara',
            descripcion: 'Escanea el código QR de tu folio.',
            estado: _estados[Permission.camera],
            textoBoton: 'Escanear QR',
            onPressed: _escanearQR,
            resultado: _qr == null ? null : 'Folio leído: $_qr',
            planAlterno: _rechazados.contains(Permission.camera)
                ? const _PlanAlterno(
                    mensaje: 'Sin cámara: ingresa el folio manualmente.',
                    etiqueta: 'Folio')
                : null,
          ),
          TarjetaPermiso(
            icono: Icons.location_on,
            titulo: 'Ubicación',
            descripcion: 'Obtiene tus coordenadas para el reporte.',
            estado: _estados[Permission.location],
            textoBoton: _cargandoGps ? 'Buscando señal...' : 'Obtener ubicación',
            onPressed: _cargandoGps ? null : _obtenerUbicacion,
            resultado: _ubicacion,
            planAlterno: _rechazados.contains(Permission.location)
                ? const _PlanAlterno(
                    mensaje: 'Sin GPS: escribe tu ubicación manualmente.',
                    etiqueta: 'Colonia / calle')
                : null,
          ),
          TarjetaPermiso(
            icono: _grabando ? Icons.stop_circle : Icons.mic,
            titulo: 'Micrófono',
            descripcion: 'Graba una nota de voz con tus observaciones.',
            estado: _estados[Permission.microphone],
            textoBoton: _grabando ? 'Detener grabación' : 'Grabar nota de voz',
            onPressed: _alternarGrabacion,
            resultado: _grabando ? '🔴 Grabando...' : _notaVoz,
            planAlterno: _rechazados.contains(Permission.microphone)
                ? const _PlanAlterno(
                    mensaje: 'Sin micrófono: escribe tus observaciones.',
                    etiqueta: 'Observaciones')
                : null,
          ),
        ],
      ),
    );
  }
}

// ---------- WIDGETS ----------
class TarjetaPermiso extends StatelessWidget {
  final IconData icono;
  final String titulo;
  final String descripcion;
  final PermissionStatus? estado;
  final String textoBoton;
  final VoidCallback? onPressed;
  final String? resultado;
  final Widget? planAlterno;

  const TarjetaPermiso({
    super.key,
    required this.icono,
    required this.titulo,
    required this.descripcion,
    required this.estado,
    required this.textoBoton,
    required this.onPressed,
    this.resultado,
    this.planAlterno,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: cs.primaryContainer,
                  child: Icon(icono, color: cs.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(titulo,
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold)),
                ),
                _ChipEstado(estado: estado),
              ],
            ),
            const SizedBox(height: 10),
            Text(descripcion, style: TextStyle(color: Colors.grey.shade700)),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton(onPressed: onPressed, child: Text(textoBoton)),
            ),
            if (resultado != null) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: cs.primaryContainer.withOpacity(0.4),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(resultado!),
              ),
            ],
            if (planAlterno != null) ...[
              const SizedBox(height: 12),
              planAlterno!,
            ],
          ],
        ),
      ),
    );
  }
}

class _ChipEstado extends StatelessWidget {
  final PermissionStatus? estado;
  const _ChipEstado({required this.estado});

  @override
  Widget build(BuildContext context) {
    String texto;
    Color color;
    if (estado == null) {
      texto = '...';
      color = Colors.grey;
    } else if (estado!.isGranted) {
      texto = 'Otorgado';
      color = Colors.green;
    } else if (estado!.isPermanentlyDenied) {
      texto = 'Bloqueado';
      color = Colors.red;
    } else {
      texto = 'No otorgado';
      color = Colors.orange;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(texto,
          style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }
}

class _PlanAlterno extends StatelessWidget {
  final String mensaje;
  final String etiqueta;
  const _PlanAlterno({required this.mensaje, required this.etiqueta});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(mensaje,
            style: const TextStyle(
                color: Colors.deepOrange, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        TextField(
          decoration: InputDecoration(
            labelText: etiqueta,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ],
    );
  }
}