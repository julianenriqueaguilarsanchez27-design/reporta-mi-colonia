import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reportamicolonia/data/auth_repository.dart';
import 'package:reportamicolonia/data/reportes_repository.dart';
import 'package:reportamicolonia/domain/estado_reporte.dart';
import 'package:reportamicolonia/domain/personal.dart';
import 'package:reportamicolonia/domain/reporte.dart';
import 'package:reportamicolonia/features/comun/estado_estilo.dart';
import 'package:reportamicolonia/features/comun/foto_reporte.dart';
import 'package:reportamicolonia/features/panel/panel_detalle_page.dart';

final todosReportesProvider = StreamProvider.autoDispose<List<Reporte>>(
  (ref) => ref.watch(reportesRepositoryProvider).todos(),
);

enum FiltroPanel {
  porModerar('Por moderar'),
  activos('Activos'),
  resueltos('Resueltos'),
  rechazados('Rechazados'),
  todos('Todos');

  const FiltroPanel(this.etiqueta);

  final String etiqueta;

  bool aplica(EstadoReporte e) => switch (this) {
        FiltroPanel.porModerar => e == EstadoReporte.recibido,
        FiltroPanel.activos =>
          e == EstadoReporte.enRevision || e == EstadoReporte.asignado || e == EstadoReporte.enProceso,
        FiltroPanel.resueltos => e == EstadoReporte.resuelto,
        FiltroPanel.rechazados => e == EstadoReporte.rechazado,
        FiltroPanel.todos => true,
      };
}

enum OrdenPanel { recientes, afectados }

class PanelHomePage extends ConsumerStatefulWidget {
  const PanelHomePage({super.key, required this.personal});

  final Personal personal;

  @override
  ConsumerState<PanelHomePage> createState() => _PanelHomePageState();
}

class _PanelHomePageState extends ConsumerState<PanelHomePage> {
  late FiltroPanel _filtro =
      widget.personal.esModerador ? FiltroPanel.porModerar : FiltroPanel.activos;
  OrdenPanel _orden = OrdenPanel.recientes;

  @override
  Widget build(BuildContext context) {
    final personal = widget.personal;
    final tema = Theme.of(context);
    final rol = personal.esModerador ? 'Moderador' : personal.departamento ?? 'Departamento';
    final reportes = ref.watch(todosReportesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Panel municipal'),
        actions: [
          Center(child: Text('${personal.nombre} · $rol')),
          const SizedBox(width: 8),
          TextButton.icon(
            onPressed: () => ref.read(authRepositoryProvider).salir(),
            icon: const Icon(Icons.logout),
            label: const Text('Salir'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: reportes.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, s) => Center(child: Text('No se pudieron cargar los reportes:\n$e', textAlign: TextAlign.center)),
        data: (todos) {
          final visibles = personal.esModerador
              ? todos
              : todos.where((r) => r.departamento?.name == personal.departamento).toList();
          int contar(FiltroPanel f) => visibles.where((r) => f.aplica(r.estado)).length;

          final lista = visibles.where((r) => _filtro.aplica(r.estado)).toList();
          if (_orden == OrdenPanel.afectados) {
            lista.sort((a, b) => b.afectados.compareTo(a.afectados));
          } else {
            lista.sort((a, b) => b.creadoEn.compareTo(a.creadoEn));
          }

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1100),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        if (personal.esModerador)
                          _Indicador(titulo: 'Por moderar', valor: contar(FiltroPanel.porModerar), color: Colors.blueGrey),
                        _Indicador(titulo: 'Activos', valor: contar(FiltroPanel.activos), color: Colors.orange),
                        _Indicador(titulo: 'Resueltos', valor: contar(FiltroPanel.resueltos), color: Colors.green),
                        _Indicador(titulo: 'Total', valor: visibles.length, color: tema.colorScheme.primary),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final f in FiltroPanel.values)
                                if (personal.esModerador || f != FiltroPanel.porModerar)
                                  ChoiceChip(
                                    label: Text('${f.etiqueta} (${contar(f)})'),
                                    selected: _filtro == f,
                                    onSelected: (_) => setState(() => _filtro = f),
                                  ),
                            ],
                          ),
                        ),
                        DropdownButton<OrdenPanel>(
                          value: _orden,
                          onChanged: (o) => setState(() => _orden = o ?? _orden),
                          items: const [
                            DropdownMenuItem(value: OrdenPanel.recientes, child: Text('Más recientes')),
                            DropdownMenuItem(value: OrdenPanel.afectados, child: Text('Más afectados')),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: lista.isEmpty
                        ? const Center(child: Text('No hay reportes en esta vista.'))
                        : ListView.separated(
                            padding: const EdgeInsets.all(16),
                            itemCount: lista.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 8),
                            itemBuilder: (_, i) => _FilaReporte(reporte: lista[i], personal: personal),
                          ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Indicador extends StatelessWidget {
  const _Indicador({required this.titulo, required this.valor, required this.color});

  final String titulo;
  final int valor;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 180,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titulo),
          const SizedBox(height: 4),
          Text('$valor', style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: color)),
        ],
      ),
    );
  }
}

class _FilaReporte extends StatelessWidget {
  const _FilaReporte({required this.reporte, required this.personal});

  final Reporte reporte;
  final Personal personal;

  @override
  Widget build(BuildContext context) {
    final r = reporte;
    final prioridadColor = switch (r.prioridad) {
      Prioridad.alta => Colors.red,
      Prioridad.media => Colors.orange,
      Prioridad.baja => Colors.grey,
    };
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: SizedBox(width: 72, height: 72, child: FotoReporte(fotoId: r.fotoId, altura: 72)),
        title: Text('${r.categoria.etiqueta} · ${r.folio}'),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(formatoFecha(r.creadoEn)),
            Row(
              children: [
                Icon(Icons.groups_outlined, size: 16, color: prioridadColor),
                const SizedBox(width: 4),
                Text(
                  '${r.afectados} afectados · Prioridad ${r.prioridad.name}',
                  style: TextStyle(color: prioridadColor),
                ),
              ],
            ),
            if (r.referencia.isNotEmpty) Text(r.referencia, maxLines: 1, overflow: TextOverflow.ellipsis),
          ],
        ),
        trailing: EstadoChip(estado: r.estado),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => PanelDetallePage(reporteId: r.id, personal: personal)),
        ),
      ),
    );
  }
}