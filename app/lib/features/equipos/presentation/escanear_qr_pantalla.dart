// Escáner del QR de un equipo. Capa: features/equipos/presentation (RF-05, RF-09).
import 'package:app_settings/app_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../../core/errores/mensaje_error.dart';
import '../../../core/tema/tokens.dart';
import '../../tickets/domain/codigo_qr.dart';
import '../../tickets/presentation/tickets_providers.dart';
import '../domain/equipo.dart';

/// Rutas `/empleado/escanear` (reportar falla) y `/tecnico/escanear` (registrar mantenimiento).
/// Al leer el QR de un equipo vigente llama a [alEncontrar]; cada rol decide a dónde ir.
class EscanearQrPantalla extends ConsumerStatefulWidget {
  final void Function(BuildContext context, Equipo equipo) alEncontrar;

  /// Botón opcional al pie (el empleado puede elegir de su lista en vez de escanear).
  final ({String texto, VoidCallback alPresionar})? alternativa;
  const EscanearQrPantalla({
    super.key,
    required this.alEncontrar,
    this.alternativa,
  });

  @override
  ConsumerState<EscanearQrPantalla> createState() => _EscanearQrPantallaState();
}

class _EscanearQrPantallaState extends ConsumerState<EscanearQrPantalla> {
  final _controlador = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
  );
  bool _procesando = false;
  String? _ultimoLeido;

  @override
  void dispose() {
    _controlador.dispose();
    super.dispose();
  }

  Future<void> _alDetectar(BarcodeCapture captura) async {
    final leido = captura.barcodes.firstOrNull?.rawValue;
    // La cámara entrega el mismo código muchas veces por segundo: se procesa una vez.
    if (_procesando || leido == null || leido == _ultimoLeido) return;
    _procesando = true;
    _ultimoLeido = leido;
    try {
      final codigo = codigoDesdeQr(leido);
      if (codigo == null) {
        return _avisar('Este QR no es de un equipo del sistema');
      }
      final equipo = await ref
          .read(equiposTicketsRepoProvider)
          .buscarPorCodigo(codigo);
      if (equipo == null) return _avisar('No encontramos ese equipo');
      if (equipo.estado == EstadoEquipo.dadoDeBaja) {
        return _avisar('Este equipo está dado de baja');
      }
      if (mounted) widget.alEncontrar(context, equipo);
    } catch (e) {
      _avisar(mensajeDeError(e));
    } finally {
      _procesando = false;
    }
  }

  void _avisar(String texto) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(texto)));
    // Permite volver a leer el mismo código después de unos segundos.
    Future.delayed(const Duration(seconds: 3), () => _ultimoLeido = null);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Escanea el QR del equipo')),
      body: Stack(
        children: [
          MobileScanner(
            controller: _controlador,
            onDetect: _alDetectar,
            errorBuilder: (context, error) => _ErrorCamara(error: error),
          ),
          IgnorePointer(
            child: Center(
              child: Container(
                width: 240,
                height: 240,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.white, width: 3),
                  borderRadius: BorderRadius.circular(radioTarjeta),
                ),
              ),
            ),
          ),
          if (widget.alternativa case final alt?)
            Positioned(
              left: espacio24,
              right: espacio24,
              bottom: espacio32,
              child: FilledButton.tonalIcon(
                onPressed: alt.alPresionar,
                icon: const Icon(Icons.list_alt),
                label: Text(alt.texto),
              ),
            ),
        ],
      ),
    );
  }
}

class _ErrorCamara extends StatelessWidget {
  final MobileScannerException error;
  const _ErrorCamara({required this.error});

  @override
  Widget build(BuildContext context) {
    final sinPermiso =
        error.errorCode == MobileScannerErrorCode.permissionDenied;
    return ColoredBox(
      color: colorFondoPagina,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(espacio24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.no_photography_outlined,
                size: 48,
                color: colorTextoSecundario,
              ),
              const SizedBox(height: espacio16),
              Text(
                sinPermiso
                    ? 'Para escanear el QR, permite el uso de la cámara.'
                    : 'No se pudo abrir la cámara.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: tamano16, color: colorTexto),
              ),
              if (sinPermiso) ...[
                const SizedBox(height: espacio16),
                FilledButton(
                  onPressed: () => AppSettings.openAppSettings(),
                  child: const Text('Abrir ajustes'),
                ),
              ],
              // Deja espacio para el botón "Elegir de mis equipos".
              const SizedBox(height: 96),
            ],
          ),
        ),
      ),
    );
  }
}
