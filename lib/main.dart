import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'permisos_helper.dart';

void main() => runApp(const MaterialApp(home: PantallaPermisos()));

class PantallaPermisos extends StatefulWidget {
  const PantallaPermisos({super.key});
  @override
  State<PantallaPermisos> createState() => _PantallaPermisosState();
}

class _PantallaPermisosState extends State<PantallaPermisos> {
  String _resultado = 'Sin probar';

  Future<void> _probar(Permission p, String titulo, String texto, String plan) async {
    final ok = await PermisosHelper.pedirPermiso(
      context: context, permiso: p, titulo: titulo, explicacion: texto,
    );
    setState(() => _resultado = ok ? '$titulo: OTORGADO ✅' : '$titulo: NO otorgado → $plan');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Gestión de permisos')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          FilledButton(
            onPressed: () => _probar(Permission.camera, 'Acceso a Cámara',
                'Necesitamos la cámara para escanear tu código QR.', 'ingreso manual de folio'),
            child: const Text('Escanear QR (cámara)'),
          ),
          FilledButton(
            onPressed: () => _probar(Permission.location, 'Acceso a Ubicación',
                'Necesitamos tu ubicación para geolocalizar el reporte.', 'selección manual en mapa'),
            child: const Text('Geolocalizar reporte'),
          ),
          FilledButton(
            onPressed: () => _probar(Permission.microphone, 'Acceso a Micrófono',
                'Necesitamos el micrófono para dictar observaciones.', 'entrada por teclado'),
            child: const Text('Dictar observaciones'),
          ),
          const SizedBox(height: 24),
          Text(_resultado, textAlign: TextAlign.center),
        ]),
      ),
    );
  }
}