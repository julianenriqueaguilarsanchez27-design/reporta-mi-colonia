
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:reportamicolonia/data/reportes_repository.dart';
import 'package:reportamicolonia/data/ubicacion_service.dart';
import 'package:reportamicolonia/domain/reporte.dart';
import 'package:reportamicolonia/features/ciudadano/detalle_reporte_page.dart';
import 'package:reportamicolonia/features/comun/estado_estilo.dart';
import 'package:reportamicolonia/features/comun/mapa_base.dart';

class MapaCercanosPage extends ConsumerStatefulWidget {
  const MapaCercanosPage({super.key});

  @override
  ConsumerState<MapaCercanosPage> createState() => _MapaCercanosPageState();
}

class _MapaCercanosPageState extends ConsumerState<MapaCercanosPage> {
  LatLng? _centro;
  String? _aviso;

  @override
   
  void initState() {
    super.initState();
    _cargar();
  }
///al abrir la pantalla obtenemos la ubicacion, si falla abrimos zit
  Future<void> _cargar() async {
    try {
      final p = await ref.read(ubicacionServiceProvider).obtener();
      _centro = LatLng(p.latitude, p.longitude);
    } on UbicacionException catch (e) {
      _centro = centroZitacuaro;
      _aviso = e.mensaje;
    } catch (_) {
      _centro = centroZitacuaro;
      _aviso = 'No se pudo obtener tu ubicación; mostramos el centro de Zitácuaro.';
    }
    if (mounted) setState(() {});
  }

  void _resumen(Reporte r) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(r.categoria.icono),
                  const SizedBox(width: 8),
                  Expanded(child: Text(r.categoria.etiqueta, style: Theme.of(ctx).textTheme.titleLarge)),
                  EstadoChip(estado: r.estado),
                ],
              ),
              const SizedBox(height: 8),
              Text(r.folio),
              Text('${r.afectados} ${r.afectados == 1 ? 'vecino afectado' : 'vecinos afectados'}'),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => DetalleReportePage(reporteId: r.id)),
                  );
                },
                child: const Text('Ver detalle'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final centro = _centro;
    if (centro == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    
    final reportes = ref.watch(cercanosProvider((latitud: centro.latitude, longitud: centro.longitude)));
    final lista = reportes.when(
      data: (l) => l,
      loading: () => const <Reporte>[],
      error: (e, s) => const <Reporte>[],
    );
    final String mensaje;
    if (reportes.isLoading) {
      mensaje = 'Buscando reportes…';
    } else if (reportes.hasError) {
      mensaje = 'No se pudieron cargar los reportes: ${reportes.error}';
    } else {
      mensaje = '${lista.length} reportes a menos de 1 km${_aviso != null ? '\n$_aviso' : ''}';
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Problemas cerca de ti')),
      body: Stack(
        children: [
          FlutterMap(
            options: MapOptions(initialCenter: centro, initialZoom: 16),
            children: [
              capaMosaicos(),
              CircleLayer(circles: [
                CircleMarker(
                  point: centro,
                  radius: 1000,
                  useRadiusInMeter: true,
                  color: Colors.blue.withValues(alpha: 0.06),
                  borderColor: Colors.blue,
                  borderStrokeWidth: 1,
                ),
              ]),
              MarkerLayer(markers: [
                Marker(
                  point: centro,
                  width: 20,
                  height: 20,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.blue,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3),
                    ),
                  ),
                ),
                for (final r in lista)
                  Marker(
                    point: LatLng(r.latitud, r.longitud),
                    width: 44,
                    height: 44,
                    child: GestureDetector(
                      onTap: () => _resumen(r),
                      child: Container(
                        decoration: BoxDecoration(
                          color: colorEstado(r.estado),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: Icon(r.categoria.icono, color: Colors.white, size: 24),
                      ),
                    ),
                  ),
              ]),
              atribucionOsm(),
            ],
          ),
          Positioned(
            top: 12,
            left: 12,
            right: 12,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(mensaje),
              ),
            ),
          ),
        ],
      ),
    );
  }
}