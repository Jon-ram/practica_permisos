import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

class PermisosHelper {
  /// Flujo completo: verificar -> diálogo educativo -> prompt del sistema -> manejar respuesta.
  /// Devuelve true si el permiso quedó otorgado.
  static Future<bool> pedirPermiso({
    required BuildContext context,
    required Permission permiso,
    required String titulo,
    required String explicacion,
  }) async {
    var status = await permiso.status;

    if (status.isGranted) return true;

    if (status.isPermanentlyDenied) {
      if (context.mounted) _mostrarSnackAjustes(context);
      return false;
    }

    // Diálogo educativo ANTES del prompt nativo
    if (!context.mounted) return false;
    final continuar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(titulo),
        content: Text(explicacion),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Ahora no'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Continuar'),
          ),
        ],
      ),
    );
    if (continuar != true) return false;

    // Prompt nativo
    status = await permiso.request();

    if (status.isGranted) return true;

    if (status.isPermanentlyDenied && context.mounted) {
      _mostrarSnackAjustes(context);
    }
    return false;
  }

  static void _mostrarSnackAjustes(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Permiso bloqueado. Habilítalo en Ajustes.'),
        action: SnackBarAction(label: 'Ajustes', onPressed: openAppSettings),
      ),
    );
  }
}