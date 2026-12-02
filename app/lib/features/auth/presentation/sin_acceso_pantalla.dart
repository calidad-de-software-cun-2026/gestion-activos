// Pantalla de sin acceso por rol/plataforma.
// Capa: features/auth/presentation; usada por ruta /sin-acceso (RF-01).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/router/app_router.dart';
import '../../../core/tema/tokens.dart';
import '../domain/perfil.dart';
import 'sesion_provider.dart';

/// Muestra mensaje de acceso denegado y cierre de sesión. Usada por router (RF-01).
class SinAccesoPantalla extends ConsumerWidget {
  /// Crea la pantalla de sin acceso. Usada por router.
  const SinAccesoPantalla({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final estado = ref.watch(sesionControllerProvider);
    final esEscritorio = esPlataformaEscritorio();
    final perfil = estado.perfil;

    String mensaje = estado.mensaje ?? 'No tienes acceso a esta aplicación.';
    if (perfil != null) {
      if (perfil.rol == Rol.admin && !esEscritorio) {
        mensaje =
            'Esta cuenta de administrador debe usar la aplicación de escritorio.';
      } else if (perfil.rol != Rol.admin && esEscritorio) {
        mensaje =
            'Esta aplicación es solo para administradores. Usa la app móvil.';
      }
    }

    final card = Card(
      child: Padding(
        padding: const EdgeInsets.all(espacio32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Sin acceso',
              style: TextStyle(
                fontSize: tamano20,
                fontWeight: FontWeight.w600,
                color: colorTexto,
              ),
            ),
            const SizedBox(height: espacio8),
            Text(
              mensaje,
              style: const TextStyle(
                fontSize: tamano14,
                color: colorTextoSecundario,
              ),
            ),
            const SizedBox(height: espacio24),
            OutlinedButton(
              onPressed: () =>
                  ref.read(sesionControllerProvider.notifier).cerrarSesion(),
              child: const Text('Cerrar sesión'),
            ),
          ],
        ),
      ),
    );

    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(espacio24),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: esEscritorio ? 400 : double.infinity,
            ),
            child: card,
          ),
        ),
      ),
    );
  }
}
