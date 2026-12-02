// Pantalla inicial de administrador (Windows).
// Capa: features/admin/presentation; marcador de fase 4 (RF-01).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/tema/tokens.dart';
import '../../auth/presentation/sesion_provider.dart';

/// Inicio para rol admin en escritorio. Usada por router /admin.
class InicioAdminPantalla extends ConsumerWidget {
  /// Crea la pantalla inicial admin. Usada por router.
  const InicioAdminPantalla({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final perfil = ref.watch(sesionControllerProvider).perfil;
    return Scaffold(
      body: Center(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(espacio32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Hola, ${perfil?.nombre ?? ''}',
                  style: const TextStyle(
                    fontSize: tamano24,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: espacio8),
                _EtiquetaRol(texto: 'Administrador'),
                const SizedBox(height: espacio24),
                OutlinedButton(
                  onPressed: () => ref
                      .read(sesionControllerProvider.notifier)
                      .cerrarSesion(),
                  child: const Text('Cerrar sesión'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EtiquetaRol extends StatelessWidget {
  final String texto;
  const _EtiquetaRol({required this.texto});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: espacio12,
        vertical: espacio4,
      ),
      decoration: BoxDecoration(
        color: colorPrimario.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(radioPildora),
      ),
      child: Text(
        texto,
        style: const TextStyle(color: colorPrimario, fontSize: tamano12),
      ),
    );
  }
}
