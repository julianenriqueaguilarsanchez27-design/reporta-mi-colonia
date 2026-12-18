
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reportamicolonia/data/reportes_repository.dart';
import 'package:reportamicolonia/domain/reporte.dart';
import 'package:reportamicolonia/features/ciudadano/detalle_reporte_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AvisosEstado extends ConsumerStatefulWidget {
  const AvisosEstado({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<AvisosEstado> createState() => _AvisosEstadoState();
}

class _AvisosEstadoState extends ConsumerState<AvisosEstado> {
  static const _clave = 'estados_vistos';
  Map<String, String>? _vistos;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    final prefs = await SharedPreferences.getInstance();
    final texto = prefs.getString(_clave);
    final mapa = texto == null
        ? <String, String>{}
        : Map<String, String>.from(jsonDecode(texto) as Map);
    if (!mounted) return;
    _vistos = mapa;
    final actuales = ref.read(misReportesProvider).asData?.value;
    if (actuales != null) await _revisar(actuales);
  }

  Future<void> _revisar(List<Reporte> reportes) async {
    final vistos = _vistos;
    if (vistos == null) return;
    final cambios = <Reporte>[];
    for (final r in reportes) {
      if (r.pendienteDeEnvio) continue;
      final anterior = vistos[r.id];
      if (anterior != null && anterior != r.estado.name) cambios.add(r);
      vistos[r.id] = r.estado.name;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_clave, jsonEncode(vistos));
    if (cambios.isEmpty || !mounted) return;

    final unico = cambios.length == 1 ? cambios.first : null;
    final texto = unico != null
        ? 'Tu reporte ${unico.folio} ahora está: ${unico.estado.etiqueta}'
        : 'Hay ${cambios.length} novedades en tus reportes';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(texto),
        duration: const Duration(seconds: 8),
        behavior: SnackBarBehavior.floating,
        action: unico == null
            ? null
            : SnackBarAction(
                label: 'Ver',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => DetalleReportePage(reporteId: unico.id)),
                ),
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<List<Reporte>>>(misReportesProvider, (anterior, actual) {
      final lista = actual.asData?.value;
      if (lista != null) _revisar(lista);
    });
    return widget.child;
  }
}