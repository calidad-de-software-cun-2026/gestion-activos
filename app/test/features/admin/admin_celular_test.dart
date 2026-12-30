// El admin en un celular de 390 px: menú inferior y tarjetas sin desbordes (RF-01).
// Flutter marca como error cualquier "overflow", así que basta con dibujar cada pantalla.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_activos/features/admin/presentation/inicio_admin_pantalla.dart';
import 'package:gestion_activos/features/auth/domain/perfil.dart';
import 'package:gestion_activos/features/auth/presentation/sesion_provider.dart';
import 'package:gestion_activos/features/equipos/domain/equipo.dart';
import 'package:gestion_activos/features/equipos/presentation/equipos_admin_pantalla.dart';
import 'package:gestion_activos/features/tickets/data/tickets_repositorio.dart';
import 'package:gestion_activos/features/tickets/domain/ticket.dart';
import 'package:gestion_activos/features/tickets/presentation/admin_tickets_pantalla.dart';
import 'package:gestion_activos/features/tickets/presentation/tickets_providers.dart';
import 'package:gestion_activos/features/usuarios/domain/usuario.dart';
import 'package:gestion_activos/features/usuarios/presentation/usuarios_pantalla.dart';
import 'package:gestion_activos/shared/widgets/menu_acciones.dart';
import 'package:gestion_activos/shared/widgets/tabla_con_acciones.dart';

class _SesionAdmin extends SesionController {
  @override
  EstadoSesion build() => const EstadoSesion(
    cargando: false,
    perfil: Perfil(
      id: 'a1',
      nombre: 'Ana María Administradora',
      rol: Rol.admin,
      activo: true,
    ),
  );
}

/// Anota los cambios de estado en vez de ir a la base de datos.
class _TicketsFalso extends Fake implements TicketsRepositorio {
  final cambios = <(String, EstadoTicket)>[];
  @override
  Future<void> cambiarEstado(String id, EstadoTicket estado) async =>
      cambios.add((id, estado));
}

final _repoTickets = _TicketsFalso();

final _equipos = [
  const Equipo(
    id: 'e1',
    codigo: 'EQ-0001',
    tipo: 'Portátil',
    marca: 'Lenovo',
    modelo: 'ThinkPad T14 Gen 3',
    estado: EstadoEquipo.asignado,
    asignadoA: 'u3',
    asignadoNombre: 'Elena Empleada de Contabilidad',
  ),
  const Equipo(
    id: 'e2',
    codigo: 'EQ-0002',
    tipo: 'Impresora',
    estado: EstadoEquipo.enMantenimiento,
  ),
];

final _tickets = [
  const Ticket(
    id: 't1',
    equipoId: 'e1',
    creadoPor: 'u3',
    tecnicoId: null,
    estado: EstadoTicket.abierto,
    prioridad: PrioridadTicket.alta,
    descripcion:
        'La pantalla parpadea y se apaga después de unos minutos de uso',
    creadoEn: '2026-12-05T10:00:00Z',
    equipoCodigo: 'EQ-0001',
    equipoTipo: 'Portátil',
    creadorNombre: 'Elena Empleada',
  ),
];

final _usuarios = [
  const Usuario(
    id: 'a1',
    nombre: 'Ana María Administradora',
    correo: 'admin@prueba.local',
    rol: 'admin',
    activo: true,
    creadoEn: '2026-01-01',
  ),
  const Usuario(
    id: 'u3',
    nombre: 'Elena Empleada de Contabilidad',
    correo: 'empleado.contabilidad@prueba.local',
    rol: 'empleado',
    activo: false,
    creadoEn: '2026-01-01',
  ),
];

Future<void> _dibujar(
  WidgetTester tester,
  Widget pantalla,
  int indice, {
  Size tamano = const Size(390, 844),
}) async {
  tester.view.physicalSize = tamano;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sesionControllerProvider.overrideWith(_SesionAdmin.new),
        equiposProvider.overrideWith((ref) async => _equipos),
        usuariosProvider.overrideWith((ref) async => _usuarios),
        ticketsAdminProvider.overrideWith((ref) async => _tickets),
        ticketsRepoProvider.overrideWithValue(_repoTickets),
      ],
      child: MaterialApp(
        home: LayoutAdminEscritorio(
          indice: indice,
          alSeleccionar: (_) {},
          child: pantalla,
        ),
      ),
    ),
  );
  await tester.pump();
}

Future<void> _abrirMenu(WidgetTester tester, String nombre) async {
  await tester.tap(find.byTooltip('Acciones de $nombre'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Equipos: menú inferior y tarjetas con sus acciones', (
    tester,
  ) async {
    await _dibujar(tester, const EquiposAdminPantalla(), 1);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Cerrar sesión'), findsNothing); // va como ícono arriba
    expect(find.text('EQ-0001'), findsOneWidget);
    expect(find.text('Asignado a Elena Empleada de Contabilidad'), findsOne);
    expect(find.text('Devolver'), findsNothing); // vive dentro del menú
    await _abrirMenu(tester, 'EQ-0001');
    expect(find.text('Devolver'), findsOneWidget);
    expect(find.text('Dar de baja'), findsNothing); // está asignado
    await tester.tap(find.text('Devolver'));
    await tester.pumpAndSettle();
    expect(find.text('¿Devolver EQ-0001 y marcarlo disponible?'), findsOne);
  });

  testWidgets('Usuarios: tarjetas con correo y rol', (tester) async {
    await _dibujar(tester, const UsuariosPantalla(), 2);
    expect(find.text('Ana María Administradora (tú)'), findsOneWidget);
    expect(
      find.text('empleado.contabilidad@prueba.local · empleado'),
      findsOneWidget,
    );
    await _abrirMenu(tester, 'Elena Empleada de Contabilidad');
    expect(find.text('Activar'), findsOneWidget);
    expect(find.text('Desactivar'), findsNothing);
    expect(find.text('Restablecer clave'), findsNothing);
  });

  testWidgets('Tickets: tarjetas y aviso de tickets sin asignar', (
    tester,
  ) async {
    await _dibujar(tester, const AdminTicketsPantalla(), 3);
    expect(find.byType(DataTable), findsNothing);
    expect(find.textContaining('La pantalla parpadea'), findsOneWidget);
    expect(find.byTooltip('1 tickets sin asignar'), findsOneWidget);
    await _abrirMenu(tester, 'el ticket de EQ-0001');
    expect(find.text('Asignar automáticamente'), findsOneWidget);
    await tester.tap(find.text('Descartar'));
    await tester.pumpAndSettle();
    expect(find.text('Descartar ticket'), findsOneWidget);
    expect(_repoTickets.cambios, isEmpty); // nada antes de confirmar
    await tester.tap(find.text('Confirmar'));
    await tester.pumpAndSettle();
    expect(_repoTickets.cambios, [('t1', EstadoTicket.cerrado)]);
  });

  // La columna de acciones nunca debe quedar fuera de la ventana.
  for (final ancho in [720.0, 1024.0, 1280.0]) {
    for (final (pantalla, indice, nombre) in [
      (const EquiposAdminPantalla(), 1, 'EQ-0001'),
      (const UsuariosPantalla(), 2, 'Elena Empleada de Contabilidad'),
      (const AdminTicketsPantalla(), 3, 'el ticket de EQ-0001'),
    ]) {
      testWidgets('${pantalla.runtimeType} a $ancho px: menú visible', (
        tester,
      ) async {
        await _dibujar(tester, pantalla, indice, tamano: Size(ancho, 768));
        expect(find.byType(TablaConAcciones), findsOneWidget);
        final boton = tester.getRect(find.byTooltip('Acciones de $nombre'));
        expect(boton.right, lessThanOrEqualTo(ancho));
        await _abrirMenu(tester, nombre);
        expect(find.byType(PopupMenuItem<AccionMenu>), findsWidgets);
      });
    }
  }
}
