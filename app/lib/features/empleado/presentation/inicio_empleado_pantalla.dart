// Pantalla inicial de empleado (Android).
// Capa: features/empleado/presentation; marcador de fase 3 (RF-01).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/tema/tokens.dart';
import '../../auth/presentation/sesion_provider.dart';

/// Inicio para rol empleado en móvil. Usada por router /empleado.
class InicioEmpleadoPantalla extends ConsumerWidget {
  /// Crea la pantalla inicial empleado. Usada por router.
  const InicioEmpleadoPantalla({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final perfil = ref.watch(sesionControllerProvider).perfil;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(espacio24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hola, ${perfil?.nombre ?? ''}',
                style: const TextStyle(
                  fontSize: tamano24,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: espacio8),
              _EtiquetaRol(texto: 'Empleado'),
              const Spacer(),
              OutlinedButton(
                onPressed: () =>
                    ref.read(sesionControllerProvider.notifier).cerrarSesion(),
                child: const Text('Cerrar sesión'),
              ),
            ],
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
