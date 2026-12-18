
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:reportamicolonia/data/auth_repository.dart';
import 'package:reportamicolonia/data/reportes_repository.dart';
import 'package:reportamicolonia/domain/estado_reporte.dart';
import 'package:reportamicolonia/domain/reporte.dart';
import 'package:reportamicolonia/features/comun/estado_estilo.dart';
import 'package:reportamicolonia/features/comun/foto_reporte.dart';
import 'package:reportamicolonia/features/comun/mapa_base.dart';

class DetalleReportePage extends ConsumerWidget {
  const DetalleReportePage({super.key, required this.reporteId});

  final String reporteId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reporte = ref.watch(reporteProvider(reporteId));
    final uid = ref.watch(sesionProvider).value?.uid;
    return Scaffold(
      appBar: AppBar(title: const Text('Detalle del reporte')),
      body: reporte.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, s) => Center(child: Text('No se pudo cargar el reporte.\n$e', textAlign: TextAlign.center)),
        data: (r) => r == null
            ? const Center(child: Text('Este reporte no existe o no tienes acceso.'))
            : _Contenido(reporte: r, esAutor: r.autorUid == uid),
      ),
    );
  }
}

class _Contenido extends StatelessWidget {
  const _Contenido({required this.reporte, required this.esAutor});

  final Reporte reporte;
  final bool esAutor;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final r = reporte;
    final punto = LatLng(r.latitud, r.longitud);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        FotoReporte(fotoId: r.fotoId),
        const SizedBox(height: 16),
        Row(
          children: [
            Icon(r.categoria.icono, color: tema.colorScheme.primary),
            const SizedBox(width: 8),
            Expanded(child: Text(r.categoria.etiqueta, style: tema.textTheme.titleLarge)),
            EstadoChip(estado: r.estado),
          ],
        ),
        SelectableText('Folio ${r.folio}', style: tema.textTheme.bodyMedium),
        if (r.pendienteDeEnvio)
          const _Aviso(
            icono: Icons.cloud_upload_outlined,
            texto: 'Pendiente de envío: se subirá cuando tengas señal.',
            color: Colors.orange,
          ),
        const SizedBox(height: 12),
        Text(r.estado.descripcion, style: tema.textTheme.bodyLarge),
        if (r.estado == EstadoReporte.rechazado && r.motivoRechazo != null)
          _Aviso(icono: Icons.info_outline, texto: 'Motivo: ${r.motivoRechazo}', color: Colors.red),
        const SizedBox(height: 16),
        _Dato(icono: Icons.groups_outlined, texto: '${r.afectados} ${r.afectados == 1 ? 'vecino afectado' : 'vecinos afectados'}'),
        _Dato(icono: Icons.flag_outlined, texto: 'Prioridad ${r.prioridad.name}'),
        if (r.departamento != null) _Dato(icono: Icons.account_balance_outlined, texto: r.departamento!.etiqueta),
        if (r.referencia.isNotEmpty) _Dato(icono: Icons.place_outlined, texto: r.referencia),
        if (r.descripcion.isNotEmpty) _Dato(icono: Icons.notes, texto: r.descripcion),
        _Dato(icono: Icons.schedule, texto: 'Reportado el ${formatoFecha(r.creadoEn)}'),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            height: 160,
            child: FlutterMap(
              options: MapOptions(
                initialCenter: punto,
                initialZoom: 17,
                interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
              ),
              children: [
                capaMosaicos(),
                MarkerLayer(markers: [
                  Marker(
                    point: punto,
                    width: 40,
                    height: 40,
                    child: Icon(Icons.location_pin, size: 40, color: tema.colorScheme.error),
                  ),
                ]),
                atribucionOsm(),
              ],
            ),
          ),
        ),
        if (!esAutor && r.estado.esPublico && !r.estado.esFinal) ...[
          const SizedBox(height: 16),
          _BotonApoyo(reporteId: r.id),
        ],
        if (r.estado == EstadoReporte.resuelto && r.evidenciaFotoId != null) ...[
          const SizedBox(height: 24),
          Text('Evidencia de la solución', style: tema.textTheme.titleMedium),
          const SizedBox(height: 8),
          FotoReporte(fotoId: r.evidenciaFotoId!),
        ],
        const SizedBox(height: 24),
        Text('Historial', style: tema.textTheme.titleMedium),
        const SizedBox(height: 8),
        for (final evento in r.historial.reversed) _EventoTile(evento: evento),
      ],
    );
  }
}

class _Dato extends StatelessWidget {
  const _Dato({required this.icono, required this.texto});

  final IconData icono;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icono, size: 20),
          const SizedBox(width: 12),
          Expanded(child: Text(texto)),
        ],
      ),
    );
  }
}

class _Aviso extends StatelessWidget {
  const _Aviso({required this.icono, required this.texto, required this.color});

  final IconData icono;
  final String texto;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icono, color: color),
          const SizedBox(width: 8),
          Expanded(child: Text(texto)),
        ],
      ),
    );
  }
}

class _EventoTile extends StatelessWidget {
  const _EventoTile({required this.evento});

  final EventoHistorial evento;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 4),
            width: 12,
            height: 12,
            decoration: BoxDecoration(color: colorEstado(evento.estado), shape: BoxShape.circle),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(evento.estado.etiqueta, style: const TextStyle(fontWeight: FontWeight.w600)),
                Text(formatoFecha(evento.fecha), style: tema.textTheme.bodySmall),
                if (evento.nota != null) Text(evento.nota!),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BotonApoyo extends ConsumerWidget {
  const _BotonApoyo({required this.reporteId});

  final String reporteId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final yaApoyo = ref.watch(yaApoyoProvider(reporteId)).when(
          data: (v) => v,
          loading: () => false,
          error: (e, s) => false,
        );
    if (yaApoyo) {
      return OutlinedButton.icon(
        onPressed: null,
        icon: const Icon(Icons.check),
        label: const Text('Ya confirmaste este problema'),
      );
    }
    return FilledButton.icon(
      onPressed: () async {
        final uid = ref.read(authRepositoryProvider).usuarioActual?.uid;
        if (uid == null) return;
        final mensajero = ScaffoldMessenger.of(context);
        final sumado = await ref.read(reportesRepositoryProvider).apoyar(reporteId, uid);
        ref.invalidate(yaApoyoProvider(reporteId));
        mensajero.showSnackBar(SnackBar(
          content: Text(sumado ? 'Gracias, sumamos tu apoyo' : 'Ya habías confirmado este problema'),
        ));
      },
      icon: const Icon(Icons.front_hand_outlined),
      label: const Text('A mí también me afecta'),
    );
  }
}