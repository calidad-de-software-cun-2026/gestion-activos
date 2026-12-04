// Escáner QR con mobile_scanner. Capa: features/tickets/presentation (RF-05).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/api/cliente_api.dart';
import '../../../core/tema/tokens.dart';
import '../../equipos/data/equipos_repositorio.dart';
import '../domain/codigo_qr.dart';
import 'reportar_ticket_pantalla.dart';

final _eqRepoP = Provider(
  (ref) => EquiposRepositorio(
    Supabase.instance.client,
    ClienteApi(Supabase.instance.client),
  ),
);

class EscanearQrPantalla extends ConsumerStatefulWidget {
  const EscanearQrPantalla({super.key});

  @override
  ConsumerState<EscanearQrPantalla> createState() => _EscanearQrPantallaState();
}

class _EscanearQrPantallaState extends ConsumerState<EscanearQrPantalla> {
  bool procesando = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Escanear QR de equipo')),
      body: Stack(
        children: [
          MobileScanner(
            onDetect: (capture) async {
              if (procesando) return;
              final barcodes = capture.barcodes;
              for (final b in barcodes) {
                final val = b.rawValue;
                if (val != null) {
                  await _procesarCodigo(val);
                  break;
                }
              }
            },
          ),
          Center(
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white, width: 3),
                borderRadius: BorderRadius.circular(radioTarjeta),
              ),
            ),
          ),
          Positioned(
            bottom: 40,
            left: 24,
            right: 24,
            child: FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar / Elegir de mis equipos'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _procesarCodigo(String leido) async {
    setState(() => procesando = true);
    final cod = codigoDesdeQr(leido);
    if (cod == null) {
      _mostrarError('Este QR no es de un equipo del sistema');
      return;
    }

    try {
      final equipos = await ref.read(_eqRepoP).listar();
      final equipo = equipos.where((e) => e.codigo == cod).firstOrNull;
      if (equipo == null) {
        _mostrarError('No encontramos ese equipo');
        return;
      }
      if (equipo.estado.name == 'dadoDeBaja') {
        _mostrarError('Este equipo está dado de baja');
        return;
      }

      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => ReportarTicketPantalla(
              equipoId: equipo.id,
              equipoCodigo: equipo.codigo,
              equipoTipo: equipo.tipo,
            ),
          ),
        );
      }
    } catch (_) {
      _mostrarError('Error al buscar equipo');
    }
  }

  void _mostrarError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(msg), backgroundColor: colorError));
    setState(() => procesando = false);
  }
}
