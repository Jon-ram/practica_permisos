import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class PantallaQR extends StatefulWidget {
  const PantallaQR({super.key});

  @override
  State<PantallaQR> createState() => _PantallaQRState();
}

class _PantallaQRState extends State<PantallaQR> {
  bool _leido = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Escanear código QR')),
      body: Stack(
        children: [
          MobileScanner(
            onDetect: (captura) {
              if (_leido || captura.barcodes.isEmpty) return;
              final valor = captura.barcodes.first.rawValue;
              if (valor != null) {
                _leido = true;
                Navigator.pop(context, valor);
              }
            },
          ),
          Center(
            child: Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white, width: 3),
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
          const Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Text(
                'Apunta la cámara al código QR',
                style: TextStyle(color: Colors.white, fontSize: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }
}