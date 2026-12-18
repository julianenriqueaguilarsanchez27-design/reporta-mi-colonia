
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reportamicolonia/data/reportes_repository.dart';
import 'package:reportamicolonia/domain/reporte.dart';
import 'package:reportamicolonia/features/ciudadano/detalle_reporte_page.dart';
import 'package:reportamicolonia/features/comun/estado_estilo.dart';

class MisReportesPage extends ConsumerWidget {
  const MisReportesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ///lista conectada en tiempo real, si mod aprueba cambia a en revision
    final reportes = ref.watch(misReportesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Mis reportes')),
      body: reportes.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, s) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('No se pudieron cargar tus reportes.\n$e', textAlign: TextAlign.center),
          ),
        ),
        data: (lista) => lista.isEmpty
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('Todavía no has hecho reportes.', textAlign: TextAlign.center),
                ),
              )
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: lista.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (_, i) => _TarjetaReporte(reporte: lista[i]),
              ),
      ),
    );
  }
}

class _TarjetaReporte extends StatelessWidget {
  const _TarjetaReporte({required this.reporte});

  final Reporte reporte;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final color = colorEstado(reporte.estado);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => DetalleReportePage(reporteId: reporte.id)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: color.withValues(alpha: 0.15),
                child: Icon(reporte.categoria.icono, color: color),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(reporte.categoria.etiqueta, style: tema.textTheme.titleMedium),
                    Text(reporte.folio, style: tema.textTheme.bodySmall),
                    const SizedBox(height: 4),
                    Text(formatoFecha(reporte.creadoEn), style: tema.textTheme.bodySmall),
                    if (reporte.pendienteDeEnvio)
                      const Padding(
                        padding: EdgeInsets.only(top: 4),
                        child: Row(
                          children: [
                            Icon(Icons.cloud_upload_outlined, size: 16, color: Colors.orange),
                            SizedBox(width: 4),
                            Text('Pendiente de envío', style: TextStyle(color: Colors.orange)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              EstadoChip(estado: reporte.estado),
            ],
          ),
        ),
      ),
    );
  }
}