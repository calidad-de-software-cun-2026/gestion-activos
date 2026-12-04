// Providers de tickets compartidos por los 3 roles. Capa: features/tickets/presentation.
import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/api/cliente_api.dart';
import '../../auth/presentation/sesion_provider.dart';
import '../../equipos/data/equipos_repositorio.dart';
import '../../equipos/domain/equipo.dart';
import '../data/fotos_repositorio.dart';
import '../data/tickets_repositorio.dart';
import '../domain/acciones_admin.dart';
import '../domain/ticket.dart';

final ticketsRepoProvider = Provider(
  (ref) => TicketsRepositorio(
    Supabase.instance.client,
    ClienteApi(Supabase.instance.client),
  ),
);
final fotosRepoProvider = Provider(
  (ref) => FotosRepositorio(Supabase.instance.client),
);
final equiposTicketsRepoProvider = Provider(
  (ref) => EquiposRepositorio(
    Supabase.instance.client,
    ClienteApi(Supabase.instance.client),
  ),
);

/// Emite cada vez que cambia un ticket visible para el usuario (Realtime respeta RLS).
/// Las listas y detalles lo observan para recargarse solos. Canal único por suscripción.
final cambiosTicketsProvider = StreamProvider.autoDispose<int>((ref) {
  final cliente = Supabase.instance.client;
  final controlador = StreamController<int>();
  var n = 0;
  controlador.add(n);
  final canal = cliente
      .channel('tickets-${DateTime.now().microsecondsSinceEpoch}')
      .onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'tickets',
        callback: (_) => controlador.add(++n),
      )
      .subscribe();
  ref.onDispose(() {
    cliente.removeChannel(canal);
    controlador.close();
  });
  return controlador.stream;
});

String? _miId(Ref ref) => ref.watch(sesionControllerProvider).perfil?.id;

final ticketsAdminProvider = FutureProvider.autoDispose<List<Ticket>>((ref) {
  ref.watch(cambiosTicketsProvider);
  return ref.watch(ticketsRepoProvider).listar();
});

final ticketsEmpleadoProvider = FutureProvider.autoDispose<List<Ticket>>((
  ref,
) async {
  ref.watch(cambiosTicketsProvider);
  final uid = _miId(ref);
  if (uid == null) return [];
  return ref.watch(ticketsRepoProvider).listarDeEmpleado(uid);
});

/// `resueltos = false`: "Por atender"; `true`: "Resueltos (30 días)".
final ticketsTecnicoProvider = FutureProvider.autoDispose
    .family<List<Ticket>, bool>((ref, resueltos) async {
      ref.watch(cambiosTicketsProvider);
      final uid = _miId(ref);
      if (uid == null) return [];
      final lista = await ref
          .watch(ticketsRepoProvider)
          .listarDeTecnico(uid, resueltos: resueltos);
      return ordenarPorPrioridad(lista);
    });

final ticketProvider = FutureProvider.autoDispose.family<Ticket, String>((
  ref,
  id,
) {
  ref.watch(cambiosTicketsProvider);
  return ref.watch(ticketsRepoProvider).obtener(id);
});

final eventosTicketProvider = FutureProvider.autoDispose
    .family<List<EventoTicket>, String>((ref, id) {
      ref.watch(cambiosTicketsProvider);
      return ref.watch(ticketsRepoProvider).eventos(id);
    });

final fotosTicketProvider = FutureProvider.autoDispose
    .family<List<FotoTicket>, String>(
      (ref, id) => ref.watch(fotosRepoProvider).listar(id),
    );

final misEquiposProvider = FutureProvider.autoDispose<List<Equipo>>((
  ref,
) async {
  final uid = _miId(ref);
  if (uid == null) return [];
  return ref.watch(equiposTicketsRepoProvider).listarMisEquipos(uid);
});

final cargaTecnicosProvider = FutureProvider.autoDispose<List<CargaTecnico>>(
  (ref) => ref.watch(ticketsRepoProvider).cargaTecnicos(),
);
