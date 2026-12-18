import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geoflutterfire_plus/geoflutterfire_plus.dart';
import 'package:intl/intl.dart';
import 'package:reportamicolonia/core/folio.dart';
import 'package:reportamicolonia/data/auth_repository.dart';
import 'package:reportamicolonia/data/fotos_repository.dart';
import 'package:reportamicolonia/domain/categoria.dart';
import 'package:reportamicolonia/domain/departamento.dart';
import 'package:reportamicolonia/domain/estado_reporte.dart';
import 'package:reportamicolonia/domain/reporte.dart';

class NuevoReporte {
  const NuevoReporte({
    required this.categoria,
    required this.latitud,
    required this.longitud,
    required this.fotoJpg,
    this.descripcion = '',
    this.referencia = '',
  });

  final Categoria categoria;
  final double latitud;
  final double longitud;
  final Uint8List fotoJpg;
  final String descripcion;
  final String referencia;
}

class ReportesRepository {
  ReportesRepository(this._db, this._fotos);

  final FirebaseFirestore _db;
  final FotosRepository _fotos;

  static const limiteDiario = 10;

  CollectionReference<Map<String, dynamic>> get _reportes => _db.collection('reportes');

  static String _hoy() => DateFormat('yyyy-MM-dd').format(DateTime.now());

  DocumentReference<Map<String, dynamic>> _limite(String uid) => _db.collection('limites').doc(uid);

  Future<int?> reportesDeHoy(String uid) async {
    try {
      final doc = await _limite(uid).get().timeout(const Duration(seconds: 3));
      final datos = doc.data();
      if (datos == null || datos['fecha'] != _hoy()) return 0;
      return (datos['cantidad'] as num?)?.toInt() ?? 0;
    } catch (_) {
      return null;
    }
  }

  String crear(NuevoReporte nuevo, String autorUid, {int? reportesHoy}) {
    final ref = _reportes.doc();
    final ahora = DateTime.now();
    final folio = generarFolio(ref.id, ahora);
    final fotoId = _fotos.nuevoId();
    final punto = GeoFirePoint(GeoPoint(nuevo.latitud, nuevo.longitud));
    final lote = _db.batch();

    _fotos.agregarAlLote(lote, id: fotoId, jpg: nuevo.fotoJpg, autorUid: autorUid);
    lote.set(ref, {
      'folio': folio,
      'categoria': nuevo.categoria.name,
      'descripcion': nuevo.descripcion.trim(),
      'referencia': nuevo.referencia.trim(),
      'posicion': punto.data,
      'fotoId': fotoId,
      'autorUid': autorUid,
      'estado': EstadoReporte.recibido.name,
      'publico': false,
      'departamento': null,
      'afectados': 1,
      'creadoEn': Timestamp.fromDate(ahora),
      'actualizadoEn': Timestamp.fromDate(ahora),
      'historial': [EventoHistorial(estado: EstadoReporte.recibido, fecha: ahora).toMap()],
    });

    if (reportesHoy == null) {
      lote.set(
        _limite(autorUid),
        {'fecha': _hoy(), 'cantidad': FieldValue.increment(1)},
        SetOptions(merge: true),
      );
    } else {
      lote.set(_limite(autorUid), {'fecha': _hoy(), 'cantidad': reportesHoy + 1});
    }

    lote.commit().catchError((Object e) {
      debugPrint('No se pudo enviar el reporte $folio: $e');
    });
    return folio;
  }

  Stream<List<Reporte>> misReportes(String uid) => _reportes
      .where('autorUid', isEqualTo: uid)
      .snapshots(includeMetadataChanges: true)
      .map((s) => s.docs.map(Reporte.fromDoc).toList()
        ..sort((a, b) => b.creadoEn.compareTo(a.creadoEn)));

  Stream<Reporte?> porId(String id) => _reportes
      .doc(id)
      .snapshots(includeMetadataChanges: true)
      .map((d) => d.exists ? Reporte.fromDoc(d) : null);

  Stream<List<Reporte>> cercanos({
    required double latitud,
    required double longitud,
    double radioKm = 1,
  }) {
    final limite = DateTime.now().subtract(const Duration(days: 90));
    return GeoCollectionReference<Map<String, dynamic>>(_reportes)
        .subscribeWithin(
          center: GeoFirePoint(GeoPoint(latitud, longitud)),
          radiusInKm: radioKm,
          field: 'posicion',
          geopointFrom: (d) => (d['posicion'] as Map<String, dynamic>)['geopoint'] as GeoPoint,
          queryBuilder: (q) => q.where('publico', isEqualTo: true),
          strictMode: true,
        )
        .map((docs) => docs
            .map(Reporte.fromDoc)
            .where((r) => r.creadoEn.isAfter(limite))
            .toList());
  }

  Future<bool> yaApoyo(String reporteId, String uid) async {
    final doc = await _reportes.doc(reporteId).collection('apoyos').doc(uid).get();
    return doc.exists;
  }

  Future<bool> apoyar(String reporteId, String uid) async {
    try {
      if (await yaApoyo(reporteId, uid)) return false;
    } catch (_) {}
    final lote = _db.batch();
    lote.set(_reportes.doc(reporteId).collection('apoyos').doc(uid), {'fecha': Timestamp.now()});
    lote.update(_reportes.doc(reporteId), {'afectados': FieldValue.increment(1)});
    lote.commit().catchError((Object e) {
      debugPrint('No se pudo registrar el apoyo: $e');
    });
    return true;
  }

  Stream<List<Reporte>> todos() => _reportes
      .orderBy('creadoEn', descending: true)
      .limit(300)
      .snapshots()
      .map((s) => s.docs.map(Reporte.fromDoc).toList());

  Map<String, dynamic> _cambio(EstadoReporte estado, {String? nota}) {
    final ahora = DateTime.now();
    return {
      'estado': estado.name,
      'publico': estado.esPublico,
      'actualizadoEn': Timestamp.fromDate(ahora),
      'historial': FieldValue.arrayUnion([
        EventoHistorial(estado: estado, fecha: ahora, nota: nota).toMap(),
      ]),
    };
  }

  Future<void> aprobar(String id) => _reportes.doc(id).update(_cambio(EstadoReporte.enRevision));

  Future<void> rechazar(String id, String motivo) => _reportes.doc(id).update({
        ..._cambio(EstadoReporte.rechazado, nota: motivo),
        'motivoRechazo': motivo,
      });

  Future<void> asignar(String id, Departamento departamento) => _reportes.doc(id).update({
        ..._cambio(EstadoReporte.asignado, nota: 'Enviado a ${departamento.etiqueta}'),
        'departamento': departamento.name,
      });

  Future<void> iniciar(String id) => _reportes.doc(id).update(_cambio(EstadoReporte.enProceso));

  Future<void> resolver(String id, Uint8List evidenciaJpg, String uid, {String? nota}) {
    final fotoId = _fotos.nuevoId();
    final lote = _db.batch();
    _fotos.agregarAlLote(lote, id: fotoId, jpg: evidenciaJpg, autorUid: uid);
    lote.update(_reportes.doc(id), {
      ..._cambio(EstadoReporte.resuelto, nota: nota),
      'evidenciaFotoId': fotoId,
    });
    return lote.commit();
  }
}

final reportesRepositoryProvider = Provider<ReportesRepository>(
  (ref) => ReportesRepository(FirebaseFirestore.instance, ref.watch(fotosRepositoryProvider)),
);

final misReportesProvider = StreamProvider<List<Reporte>>((ref) {
  final usuario = ref.watch(sesionProvider).value;
  if (usuario == null) return Stream.value(const []);
  return ref.watch(reportesRepositoryProvider).misReportes(usuario.uid);
});

final reporteProvider = StreamProvider.family<Reporte?, String>(
  (ref, id) => ref.watch(reportesRepositoryProvider).porId(id),
);

final yaApoyoProvider = FutureProvider.autoDispose.family<bool, String>((ref, reporteId) async {
  final usuario = ref.watch(sesionProvider).value;
  if (usuario == null) return false;
  return ref.watch(reportesRepositoryProvider).yaApoyo(reporteId, usuario.uid);
});

final cercanosProvider = StreamProvider.autoDispose
    .family<List<Reporte>, ({double latitud, double longitud})>(
  (ref, centro) => ref
      .watch(reportesRepositoryProvider)
      .cercanos(latitud: centro.latitud, longitud: centro.longitud),
);