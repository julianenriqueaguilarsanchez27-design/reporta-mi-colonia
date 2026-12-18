import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:reportamicolonia/data/auth_repository.dart';
import 'package:reportamicolonia/data/fotos_repository.dart';
import 'package:reportamicolonia/data/reportes_repository.dart';
import 'package:reportamicolonia/data/rostros_service.dart';
import 'package:reportamicolonia/data/ubicacion_service.dart';
import 'package:reportamicolonia/domain/categoria.dart';
import 'package:reportamicolonia/domain/reporte.dart';
import 'package:reportamicolonia/features/ciudadano/detalle_reporte_page.dart';
import 'package:reportamicolonia/features/ciudadano/reporte_enviado_page.dart';
import 'package:reportamicolonia/features/comun/foto_reporte.dart';
import 'package:reportamicolonia/features/comun/mapa_base.dart';

class NuevoReportePage extends ConsumerStatefulWidget {
  const NuevoReportePage({super.key});

  @override
  ConsumerState<NuevoReportePage> createState() => _NuevoReportePageState();
}

class _NuevoReportePageState extends ConsumerState<NuevoReportePage> {
  static const _titulos = ['¿Qué problema es?', 'Toma una foto', '¿Dónde está?', 'Confirma tu reporte'];

  int _paso = 0;
  Categoria? _categoria;
  Uint8List? _foto;
  bool _procesandoFoto = false;
  LatLng? _centroInicial;
  LatLng? _centro;
  bool _buscandoUbicacion = false;
  String? _avisoUbicacion;
  bool _revisando = false;
  bool _enviando = false;
  final _referencia = TextEditingController();
  final _descripcion = TextEditingController();

  @override
  void dispose() {
    _referencia.dispose();
    _descripcion.dispose();
    super.dispose();
  }

  String get _uid => ref.read(authRepositoryProvider).usuarioActual?.uid ?? '';

  void _aviso(String texto) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));
  }

  Future<void> _elegirFoto(ImageSource origen) async {
    final archivo = await ImagePicker().pickImage(source: origen, maxWidth: 2048);
    if (archivo == null) return;
    setState(() => _procesandoFoto = true);
    try {
      final bytes = await archivo.readAsBytes();
      final jpg = await ref.read(fotosRepositoryProvider).comprimir(bytes);
      final rostros = await ref.read(rostrosServiceProvider).contar(archivo.path);
      if (rostros > 0 && mounted) {
        final usar = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            icon: const Icon(Icons.face_retouching_off),
            title: const Text('Parece que hay una persona en la foto'),
            content: const Text(
              'Para proteger la privacidad de tus vecinos, evita que salgan personas. ¿Quieres tomar otra foto?',
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Usar de todos modos')),
              FilledButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Tomar otra')),
            ],
          ),
        );
        if (usar != true) return;
      }
      setState(() => _foto = jpg);
    } catch (_) {
      _aviso('No se pudo procesar la foto. Intenta de nuevo.');
    } finally {
      if (mounted) setState(() => _procesandoFoto = false);
    }
  }

  void _irAUbicacion() {
    setState(() => _paso = 2);
    if (_centroInicial == null) _cargarUbicacion();
  }

  Future<void> _cargarUbicacion() async {
    setState(() {
      _buscandoUbicacion = true;
      _avisoUbicacion = null;
    });
    try {
      final posicion = await ref.read(ubicacionServiceProvider).obtener();
      _centroInicial = LatLng(posicion.latitude, posicion.longitude);
    } on UbicacionException catch (e) {
      _centroInicial ??= centroZitacuaro;
      _avisoUbicacion = e.mensaje;
    } catch (_) {
      _centroInicial ??= centroZitacuaro;
      _avisoUbicacion = 'No se pudo obtener tu ubicación. Mueve el mapa hasta el lugar del problema.';
    }
    _centro = _centroInicial;
    if (mounted) setState(() => _buscandoUbicacion = false);
  }

  Future<void> _revisarDuplicados() async {
    final centro = _centro!;
    final repo = ref.read(reportesRepositoryProvider);
    setState(() => _revisando = true);
    var similares = <Reporte>[];
    try {
      final cercanos = await repo
          .cercanos(latitud: centro.latitude, longitud: centro.longitude, radioKm: 0.05)
          .first
          .timeout(const Duration(seconds: 5));
      similares = cercanos
          .where((r) => r.categoria == _categoria && !r.estado.esFinal && r.autorUid != _uid)
          .toList();
    } catch (_) {}
    if (!mounted) return;
    setState(() => _revisando = false);
    if (similares.isEmpty) {
      setState(() => _paso = 3);
      return;
    }

    final elegido = await showModalBottomSheet<Reporte>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('¿Ya está reportado?', style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: 4),
              const Text('Encontramos reportes parecidos muy cerca. Si es el mismo problema, súmate en lugar de crear otro.'),
              const SizedBox(height: 12),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 340),
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final r in similares)
                      Card(
                        child: ListTile(
                          leading: SizedBox(width: 56, height: 56, child: FotoReporte(fotoId: r.fotoId, altura: 56)),
                          title: Text(r.folio),
                          subtitle: Text('${r.afectados} vecinos afectados · ${r.estado.etiqueta}'),
                          trailing: const Text('Es este'),
                          onTap: () => Navigator.pop(ctx, r),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('No, es otro problema'),
              ),
            ],
          ),
        ),
      ),
    );

    if (!mounted) return;
    if (elegido == null) {
      setState(() => _paso = 3);
      return;
    }
    final mensajero = ScaffoldMessenger.of(context);
    final navegador = Navigator.of(context);
    final sumado = await repo.apoyar(elegido.id, _uid);
    navegador.pushReplacement(
      MaterialPageRoute(builder: (_) => DetalleReportePage(reporteId: elegido.id)),
    );
    mensajero.showSnackBar(SnackBar(
      content: Text(sumado ? 'Gracias, sumamos tu apoyo a este reporte' : 'Ya habías confirmado este reporte'),
    ));
  }

  Future<void> _enviar() async {
    setState(() => _enviando = true);
    final repo = ref.read(reportesRepositoryProvider);
    final hoy = await repo.reportesDeHoy(_uid);
    if (!mounted) return;
    if (hoy != null && hoy >= ReportesRepository.limiteDiario) {
      setState(() => _enviando = false);
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Llegaste al límite de hoy'),
          content: const Text('Puedes enviar hasta 10 reportes por día. Inténtalo mañana.'),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Entendido'))],
        ),
      );
      return;
    }
    final folio = repo.crear(
      NuevoReporte(
        categoria: _categoria!,
        latitud: _centro!.latitude,
        longitud: _centro!.longitude,
        fotoJpg: _foto!,
        descripcion: _descripcion.text,
        referencia: _referencia.text,
      ),
      _uid,
      reportesHoy: hoy,
    );
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => ReporteEnviadoPage(folio: folio)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _paso == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _paso--);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_titulos[_paso]),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(4),
            child: LinearProgressIndicator(value: (_paso + 1) / 4),
          ),
        ),
        body: SafeArea(
          child: switch (_paso) {
            0 => _pasoCategoria(),
            1 => _pasoFoto(),
            2 => _pasoUbicacion(),
            _ => _pasoConfirmar(),
          },
        ),
      ),
    );
  }

  Widget _pasoCategoria() {
    final tema = Theme.of(context);
    return GridView.count(
      crossAxisCount: 2,
      padding: const EdgeInsets.all(16),
      mainAxisSpacing: 16,
      crossAxisSpacing: 16,
      children: [
        for (final c in Categoria.values)
          Card(
            clipBehavior: Clip.antiAlias,
            color: c == _categoria ? tema.colorScheme.primaryContainer : null,
            child: InkWell(
              onTap: () => setState(() {
                _categoria = c;
                _paso = 1;
              }),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(c.icono, size: 52, color: tema.colorScheme.primary),
                  const SizedBox(height: 12),
                  Text(c.etiqueta, style: tema.textTheme.titleMedium, textAlign: TextAlign.center),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _pasoFoto() {
    final tema = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Container(
                color: tema.colorScheme.surfaceContainerHighest,
                child: _procesandoFoto
                    ? const Center(child: CircularProgressIndicator())
                    : _foto == null
                        ? const Center(
                            child: Padding(
                              padding: EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.photo_camera_outlined, size: 64),
                                  SizedBox(height: 12),
                                  Text(
                                    'Toma una foto clara del problema. Evita que salgan personas o placas de autos.',
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            ),
                          )
                        : Image.memory(_foto!, fit: BoxFit.cover),
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (_foto == null)
            FilledButton.icon(
              onPressed: _procesandoFoto ? null : () => _elegirFoto(ImageSource.camera),
              icon: const Icon(Icons.photo_camera),
              label: const Text('Tomar foto'),
            )
          else ...[
            FilledButton(onPressed: _irAUbicacion, child: const Text('Continuar')),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _procesandoFoto ? null : () => _elegirFoto(ImageSource.camera),
              icon: const Icon(Icons.refresh),
              label: const Text('Tomar otra'),
            ),
          ],
          TextButton.icon(
            onPressed: _procesandoFoto ? null : () => _elegirFoto(ImageSource.gallery),
            icon: const Icon(Icons.photo_library_outlined),
            label: const Text('Elegir de la galería'),
          ),
        ],
      ),
    );
  }

  Widget _pasoUbicacion() {
    final tema = Theme.of(context);
    if (_buscandoUbicacion || _centroInicial == null) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [CircularProgressIndicator(), SizedBox(height: 16), Text('Buscando tu ubicación…')],
        ),
      );
    }
    return Column(
      children: [
        if (_avisoUbicacion != null)
          Container(
            width: double.infinity,
            color: tema.colorScheme.errorContainer,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Expanded(child: Text(_avisoUbicacion!)),
                TextButton(onPressed: _cargarUbicacion, child: const Text('Reintentar')),
              ],
            ),
          ),
        Expanded(
          child: Stack(
            children: [
              FlutterMap(
                key: ValueKey(_centroInicial),
                options: MapOptions(
                  initialCenter: _centroInicial!,
                  initialZoom: 18,
                  onPositionChanged: (camara, _) => _centro = camara.center,
                ),
                children: [capaMosaicos(), atribucionOsm()],
              ),
              IgnorePointer(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 48),
                    child: Icon(Icons.location_pin, size: 48, color: tema.colorScheme.error),
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Mueve el mapa hasta que el pin quede justo sobre el problema.'),
              const SizedBox(height: 12),
              TextField(
                controller: _referencia,
                decoration: const InputDecoration(
                  labelText: 'Referencia (opcional)',
                  hintText: 'Frente a la tienda, esquina con…',
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _revisando ? null : _revisarDuplicados,
                child: _revisando
                    ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('Continuar'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _pasoConfirmar() {
    final tema = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Image.memory(_foto!, height: 200, fit: BoxFit.cover),
        ),
        const SizedBox(height: 16),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(_categoria!.icono, size: 36, color: tema.colorScheme.primary),
          title: Text(_categoria!.etiqueta, style: tema.textTheme.titleMedium),
          subtitle: Text(_referencia.text.isEmpty ? 'Ubicación marcada en el mapa' : _referencia.text),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _descripcion,
          maxLines: 3,
          maxLength: 280,
          decoration: const InputDecoration(labelText: 'Describe el problema (opcional)'),
        ),
        const SizedBox(height: 4),
        Text('Tus datos personales no se muestran a otros vecinos.', style: tema.textTheme.bodySmall),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _enviando ? null : _enviar,
          icon: _enviando
              ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.send),
          label: const Text('Enviar reporte'),
        ),
      ],
    );
  }
}