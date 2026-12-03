// Pantalla "Mis equipos" para empleado (Android). Capa: features/empleado/presentation (RF-04).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/errores/mensaje_error.dart';
import '../../../core/api/cliente_api.dart';
import '../../../core/tema/tokens.dart';
import '../../../shared/widgets/etiqueta_estado.dart';
import '../../auth/presentation/sesion_provider.dart';
import '../../equipos/data/equipos_repositorio.dart';
import '../../equipos/domain/equipo.dart';

final _repoProvider = Provider(
  (ref) => EquiposRepositorio(
    Supabase.instance.client,
    ClienteApi(Supabase.instance.client),
  ),
);
final misEquiposProvider = FutureProvider<List<Equipo>>((ref) async {
  final perfil = ref.watch(sesionControllerProvider).perfil;
  if (perfil == null) return [];
  return ref.watch(_repoProvider).listarMisEquipos(perfil.id);
});

/// Inicio para rol empleado en móvil: lista equipos asignados.
class InicioEmpleadoPantalla extends ConsumerWidget {
  const InicioEmpleadoPantalla({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final perfil = ref.watch(sesionControllerProvider).perfil;
    final equipos = ref.watch(misEquiposProvider);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(espacio16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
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
                        const SizedBox(height: espacio4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: espacio12,
                            vertical: espacio4,
                          ),
                          decoration: BoxDecoration(
                            color: colorPrimario.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(radioPildora),
                          ),
                          child: const Text(
                            'Empleado',
                            style: TextStyle(
                              color: colorPrimario,
                              fontSize: tamano12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => ref
                        .read(sesionControllerProvider.notifier)
                        .cerrarSesion(),
                    icon: const Icon(Icons.logout),
                  ),
                ],
              ),
              const SizedBox(height: espacio24),
              const Text(
                'Mis equipos',
                style: TextStyle(
                  fontSize: tamano20,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: espacio12),
              Expanded(
                child: equipos.when(
                  data: (lista) => RefreshIndicator(
                    onRefresh: () async {
                      ref.invalidate(misEquiposProvider);
                    },
                    child: lista.isEmpty
                        ? ListView(
                            children: const [
                              SizedBox(height: 120),
                              Center(
                                child: Text(
                                  'Aún no tienes equipos asignados',
                                  style: TextStyle(color: colorTextoSecundario),
                                ),
                              ),
                            ],
                          )
                        : ListView.separated(
                            itemCount: lista.length,
                            separatorBuilder: (_, index) =>
                                const SizedBox(height: espacio12),
                            itemBuilder: (_, i) =>
                                _TarjetaEquipo(equipo: lista[i]),
                          ),
                  ),
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Center(
                    child: Text(
                      mensajeDeError(e),
                      style: const TextStyle(color: colorError),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TarjetaEquipo extends StatelessWidget {
  final Equipo equipo;
  const _TarjetaEquipo({required this.equipo});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(espacio16),
    decoration: BoxDecoration(
      color: colorSuperficie,
      border: Border.all(color: colorBorde),
      borderRadius: BorderRadius.circular(radioTarjeta),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                equipo.codigo,
                style: const TextStyle(
                  fontSize: tamano16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            EtiquetaEstado(estado: estadoEquipoATexto(equipo.estado)),
          ],
        ),
        const SizedBox(height: espacio8),
        Text(
          equipo.tipo,
          style: const TextStyle(fontSize: tamano14, color: colorTexto),
        ),
        Text(
          [
            equipo.marca,
            equipo.modelo,
          ].whereType<String>().where((s) => s.isNotEmpty).join(' '),
          style: const TextStyle(
            fontSize: tamano14,
            color: colorTextoSecundario,
          ),
        ),
        if ((equipo.ubicacion ?? '').isNotEmpty)
          Text(
            equipo.ubicacion!,
            style: const TextStyle(
              fontSize: tamano12,
              color: colorTextoSecundario,
            ),
          ),
        const SizedBox(height: espacio12),
        OutlinedButton(
          onPressed: null,
          child: const Text('Reportar falla (Próximamente)'),
        ),
      ],
    ),
  );
}
