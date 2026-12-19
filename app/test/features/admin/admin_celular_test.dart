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
import 'package:gestion_activos/features/tickets/domain/ticket.dart';
import 'package:gestion_activos/features/tickets/presentation/admin_tickets_pantalla.dart';
import 'package:gestion_activos/features/tickets/presentation/tickets_providers.dart';
import 'package:gestion_activos/features/usuarios/domain/usuario.dart';
import 'package:gestion_activos/features/usuarios/presentation/usuarios_pantalla.dart';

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

Future<void> _dibujar(WidgetTester tester, Widget pantalla, int indice) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sesionControllerProvider.overrideWith(_SesionAdmin.new),
        equiposProvider.overrideWith((ref) async => _equipos),
        usuariosProvider.overrideWith((ref) async => _usuarios),
        ticketsAdminProvider.overrideWith((ref) async => _tickets),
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

void main() {
  testWidgets('Equipos: menú inferior y tarjetas con sus acciones', (
    tester,
  ) async {
    await _dibujar(tester, const EquiposAdminPantalla(), 1);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Cerrar sesión'), findsNothing); // va como ícono arriba
    expect(find.text('EQ-0001'), findsOneWidget);
    expect(find.text('Asignado a Elena Empleada de Contabilidad'), findsOne);
    expect(find.text('Devolver'), findsOneWidget);
  });

  testWidgets('Usuarios: tarjetas con correo y rol', (tester) async {
    await _dibujar(tester, const UsuariosPantalla(), 2);
    expect(find.text('Ana María Administradora (tú)'), findsOneWidget);
    expect(
      find.text('empleado.contabilidad@prueba.local · empleado'),
      findsOneWidget,
    );
    expect(find.text('Activar'), findsOneWidget);
  });

  testWidgets('Tickets: tarjetas y aviso de tickets sin asignar', (
    tester,
  ) async {
    await _dibujar(tester, const AdminTicketsPantalla(), 3);
    expect(find.byType(DataTable), findsNothing);
    expect(find.textContaining('La pantalla parpadea'), findsOneWidget);
    expect(find.byTooltip('1 tickets sin asignar'), findsOneWidget);
  });
}
