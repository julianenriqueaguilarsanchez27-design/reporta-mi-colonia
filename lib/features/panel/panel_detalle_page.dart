
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:reportamicolonia/data/fotos_repository.dart';
import 'package:reportamicolonia/data/reportes_repository.dart';
import 'package:reportamicolonia/domain/departamento.dart';
import 'package:reportamicolonia/domain/estado_reporte.dart';
import 'package:reportamicolonia/domain/personal.dart';
import 'package:reportamicolonia/domain/reporte.dart';
import 'package:reportamicolonia/features/comun/estado_estilo.dart';
import 'package:reportamicolonia/features/comun/foto_reporte.dart';
import 'package:reportamicolonia/features/comun/historial_reporte.dart';
import 'package:reportamicolonia/features/comun/mapa_base.dart';

class PanelDetallePage extends ConsumerWidget {
  const PanelDetallePage({super.key, required this.reporteId, required this.personal});

  final String reporteId;
  final Personal personal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reporte = ref.watch(reporteProvider(reporteId));
    return Scaffold(
      appBar: AppBar(title: const Text('Detalle del reporte')),
      body: reporte.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, s) => Center(child: Text('No se pudo cargar:\n$e', textAlign: TextAlign.center)),
        data: (r) => r == null
            ? const Center(child: Text('El reporte no existe.'))
            : _Contenido(reporte: r, personal: personal),
      ),
    );
  }
}

class _Contenido extends StatelessWidget {
  const _Contenido({required this.reporte, required this.personal});

  final Reporte reporte;
  final Personal personal;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final r = reporte;
    final punto = LatLng(r.latitud, r.longitud);
    final coordenadas = '${r.latitud.toStringAsFixed(6)}, ${r.longitud.toStringAsFixed(6)}';

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1000),
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Row(
              children: [
                Icon(r.categoria.icono, size: 32, color: tema.colorScheme.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(r.categoria.etiqueta, style: tema.textTheme.headlineSmall),
                      SelectableText('Folio ${r.folio}'),
                    ],
                  ),
                ),
                EstadoChip(estado: r.estado),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 280,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: FotoReporte(fotoId: r.fotoId, altura: 280)),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: FlutterMap(
                        options: MapOptions(initialCenter: punto, initialZoom: 17),
                        children: [
                          capaMosaicos(),
                          MarkerLayer(markers: [
                            Marker(
                              point: punto,
                              width: 44,
                              height: 44,
                              child: Icon(Icons.location_pin, size: 44, color: tema.colorScheme.error),
                            ),
                          ]),
                          atribucionOsm(),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 24,
              runSpacing: 8,
              children: [
                _Dato(icono: Icons.schedule, texto: formatoFecha(r.creadoEn)),
                _Dato(icono: Icons.groups_outlined, texto: '${r.afectados} afectados · Prioridad ${r.prioridad.name}'),
                if (r.departamento != null)
                  _Dato(icono: Icons.account_balance_outlined, texto: r.departamento!.etiqueta),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _Dato(icono: Icons.my_location, texto: coordenadas),
                    IconButton(
                      tooltip: 'Copiar coordenadas',
                      icon: const Icon(Icons.copy, size: 18),
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: coordenadas));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Coordenadas copiadas')),
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
            if (r.referencia.isNotEmpty) ...[
              const SizedBox(height: 8),
              _Dato(icono: Icons.place_outlined, texto: 'Referencia: ${r.referencia}'),
            ],
            if (r.descripcion.isNotEmpty) ...[
              const SizedBox(height: 8),
              _Dato(icono: Icons.notes, texto: r.descripcion),
            ],
            if (r.motivoRechazo != null) ...[
              const SizedBox(height: 8),
              _Dato(icono: Icons.block, texto: 'Motivo de rechazo: ${r.motivoRechazo}'),
            ],
            const Divider(height: 40),
            _Acciones(reporte: r, personal: personal),
            if (r.evidenciaFotoId != null) ...[
              const Divider(height: 40),
              Text('Evidencia de la solución', style: tema.textTheme.titleMedium),
              const SizedBox(height: 8),
              FotoReporte(fotoId: r.evidenciaFotoId!, altura: 280),
            ],
            const Divider(height: 40),
            Text('Historial', style: tema.textTheme.titleMedium),
            const SizedBox(height: 8),
            HistorialReporte(historial: r.historial),
          ],
        ),
      ),
    );
  }
}

class _Dato extends StatelessWidget {
  const _Dato({required this.icono, required this.texto});

  final IconData icono;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icono, size: 20),
        const SizedBox(width: 8),
        Flexible(child: Text(texto)),
      ],
    );
  }
}

class _Acciones extends ConsumerStatefulWidget {
  const _Acciones({required this.reporte, required this.personal});

  final Reporte reporte;
  final Personal personal;

  @override
  ConsumerState<_Acciones> createState() => _AccionesState();
}

class _AccionesState extends ConsumerState<_Acciones> {
  bool _trabajando = false;
  late Departamento? _departamento =
      widget.reporte.departamento ?? widget.reporte.categoria.departamentoSugerido;

  Future<void> _ejecutar(Future<void> Function() accion, String exito) async {
    final mensajero = ScaffoldMessenger.of(context);
    setState(() => _trabajando = true);
    try {
      await accion();
      mensajero.showSnackBar(SnackBar(content: Text(exito)));
    } catch (e) {
      mensajero.showSnackBar(SnackBar(content: Text('No se pudo completar la acción: $e')));
    } finally {
      if (mounted) setState(() => _trabajando = false);
    }
  }

  Future<void> _rechazar() async {
    final motivo = await showDialog<String>(context: context, builder: (_) => const _DialogoRechazo());
    if (motivo == null || motivo.trim().isEmpty) return;
    await _ejecutar(
      () => ref.read(reportesRepositoryProvider).rechazar(widget.reporte.id, motivo.trim()),
      'Reporte rechazado',
    );
  }

  Future<void> _resolver() async {
    final datos = await showDialog<({Uint8List foto, String nota})>(
      context: context,
      builder: (_) => const _DialogoResolver(),
    );
    if (datos == null) return;
    final nota = datos.nota.trim();
    await _ejecutar(
      () => ref.read(reportesRepositoryProvider).resolver(
            widget.reporte.id,
            datos.foto,
            widget.personal.uid,
            nota: nota.isEmpty ? null : nota,
          ),
      'Reporte resuelto con evidencia',
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.reporte;
    final esModerador = widget.personal.esModerador;
    final repo = ref.read(reportesRepositoryProvider);
    final tema = Theme.of(context);

    if (r.estado.esFinal) {
      return Text('Este reporte está cerrado (${r.estado.etiqueta}).', style: tema.textTheme.bodyLarge);
    }

    final botones = <Widget>[];
    switch (r.estado) {
      case EstadoReporte.recibido:
        if (esModerador) {
          botones.addAll([
            FilledButton.icon(
              onPressed: () => _ejecutar(() => repo.aprobar(r.id), 'Reporte aprobado y publicado'),
              icon: const Icon(Icons.check),
              label: const Text('Aprobar y publicar'),
            ),
            OutlinedButton.icon(
              onPressed: _rechazar,
              icon: const Icon(Icons.block),
              label: const Text('Rechazar'),
            ),
          ]);
        }
      case EstadoReporte.enRevision:
        if (esModerador) {
          botones.addAll([
            DropdownButtonFormField<Departamento>(
              initialValue: _departamento,
              decoration: const InputDecoration(labelText: 'Departamento responsable'),
              items: [
                for (final d in Departamento.values) DropdownMenuItem(value: d, child: Text(d.etiqueta)),
              ],
              onChanged: (d) => setState(() => _departamento = d),
            ),
            FilledButton.icon(
              onPressed: _departamento == null
                  ? null
                  : () => _ejecutar(
                        () => repo.asignar(r.id, _departamento!),
                        'Asignado a ${_departamento!.etiqueta}',
                      ),
              icon: const Icon(Icons.send),
              label: const Text('Asignar'),
            ),
            OutlinedButton.icon(
              onPressed: _rechazar,
              icon: const Icon(Icons.block),
              label: const Text('Rechazar'),
            ),
          ]);
        }
      case EstadoReporte.asignado:
        botones.add(FilledButton.icon(
          onPressed: () => _ejecutar(() => repo.iniciar(r.id), 'El reporte está en proceso'),
          icon: const Icon(Icons.construction),
          label: const Text('Iniciar trabajo'),
        ));
      case EstadoReporte.enProceso:
        botones.add(FilledButton.icon(
          onPressed: _resolver,
          icon: const Icon(Icons.task_alt),
          label: const Text('Marcar como resuelto'),
        ));
      default:
        break;
    }

    if (botones.isEmpty) {
      return const Text('No tienes acciones disponibles para este reporte.');
    }

    return AbsorbPointer(
      absorbing: _trabajando,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Acciones', style: tema.textTheme.titleMedium),
          const SizedBox(height: 12),
          for (final b in botones) Padding(padding: const EdgeInsets.only(bottom: 12), child: b),
          if (_trabajando) const LinearProgressIndicator(),
        ],
      ),
    );
  }
}

class _DialogoRechazo extends StatefulWidget {
  const _DialogoRechazo();

  @override
  State<_DialogoRechazo> createState() => _DialogoRechazoState();
}

class _DialogoRechazoState extends State<_DialogoRechazo> {
  static const _motivos = [
    'Duplicado de otro reporte',
    'La foto no muestra el problema',
    'Contenido ofensivo o datos personales en la foto',
    'No es competencia del municipio',
    'Otro',
  ];

  String? _motivo;
  final _detalle = TextEditingController();

  @override
  void dispose() {
    _detalle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Rechazar reporte'),
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('El ciudadano verá este motivo en su historial.'),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final m in _motivos)
                  ChoiceChip(
                    label: Text(m),
                    selected: _motivo == m,
                    onSelected: (_) => setState(() => _motivo = m),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _detalle,
              decoration: const InputDecoration(
                labelText: 'Detalle (opcional)',
                hintText: 'Ej. duplicado de RMC-261217-K7Q2X',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(
          onPressed: _motivo == null
              ? null
              : () {
                  final detalle = _detalle.text.trim();
                  Navigator.pop(context, detalle.isEmpty ? _motivo : '$_motivo. $detalle');
                },
          child: const Text('Rechazar'),
        ),
      ],
    );
  }
}

class _DialogoResolver extends ConsumerStatefulWidget {
  const _DialogoResolver();

  @override
  ConsumerState<_DialogoResolver> createState() => _DialogoResolverState();
}

class _DialogoResolverState extends ConsumerState<_DialogoResolver> {
  Uint8List? _foto;
  bool _procesando = false;
  final _nota = TextEditingController();

  @override
  void dispose() {
    _nota.dispose();
    super.dispose();
  }

  Future<void> _elegirFoto() async {
    final archivo = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 2048);
    if (archivo == null) return;
    setState(() => _procesando = true);
    try {
      final bytes = await archivo.readAsBytes();
      final jpg = await ref.read(fotosRepositoryProvider).comprimir(bytes);
      setState(() => _foto = jpg);
    } finally {
      if (mounted) setState(() => _procesando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Cerrar con evidencia'),
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Sube una foto del trabajo terminado. El ciudadano la verá junto a la foto original.'),
            const SizedBox(height: 12),
            if (_procesando)
              const SizedBox(height: 200, child: Center(child: CircularProgressIndicator()))
            else if (_foto != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(_foto!, height: 200, fit: BoxFit.cover),
              ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _procesando ? null : _elegirFoto,
              icon: const Icon(Icons.upload),
              label: Text(_foto == null ? 'Elegir foto de evidencia' : 'Cambiar foto'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _nota,
              decoration: const InputDecoration(
                labelText: 'Nota para el ciudadano (opcional)',
                hintText: 'Ej. Se rellenó y compactó el bache',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(
          onPressed: _foto == null ? null : () => Navigator.pop(context, (foto: _foto!, nota: _nota.text)),
          child: const Text('Marcar como resuelto'),
        ),
      ],
    );
  }
}