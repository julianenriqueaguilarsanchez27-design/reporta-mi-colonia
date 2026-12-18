
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geoflutterfire_plus/geoflutterfire_plus.dart';
import 'package:reportamicolonia/core/folio.dart';
import 'package:reportamicolonia/data/auth_repository.dart';
import 'package:reportamicolonia/data/fotos_repository.dart';
import 'package:reportamicolonia/domain/categoria.dart';
import 'package:reportamicolonia/domain/departamento.dart';
import 'package:reportamicolonia/domain/estado_reporte.dart';
import 'package:reportamicolonia/domain/reporte.dart';

class NuevoReporte {
  ///agrupamos lo que el ciudadano captura en su pantalla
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

  CollectionReference<Map<String, dynamic>> get _reportes => _db.collection('reportes');

  String crear(NuevoReporte nuevo, String autorUid) {
    ///creamos una referencoa con un id nuevo
    final ref = _reportes.doc();
    final ahora = DateTime.now();
    final folio = generarFolio(ref.id, ahora);
    final fotoId = _fotos.nuevoId();
    ///generamos el bloque de posicion con las coordenadas
    final punto = GeoFirePoint(GeoPoint(nuevo.latitud, nuevo.longitud));
    final lote = _db.batch();

///metemos la foto y reporte en un solo lote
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
      'publico': false,///para esperar la moderacion ¿
      'departamento': null,
      'afectados': 1, /// 1 es el propio autor que hace el reporte
      'creadoEn': Timestamp.fromDate(ahora),
      'actualizadoEn': Timestamp.fromDate(ahora),
      'historial': [EventoHistorial(estado: EstadoReporte.recibido, fecha: ahora).toMap()],
    });
    ///modo sin conexion, con internet se envia en 1 segundo, sin internet firestore lo guarda en el telefono y lo enviamos al recuperar la conexion
    lote.commit().catchError((Object e) {
      debugPrint('No se pudo enviar el reporte $folio: $e');
    });
    return folio;
  }

///reportes del usuario en tiempo real
  Stream<List<Reporte>> misReportes(String uid) => _reportes
      .where('autorUid', isEqualTo: uid)
      ///avisa cuando un reporte pendiente llefa al servidor
      .snapshots(includeMetadataChanges: true)
      .map((s) => s.docs.map(Reporte.fromDoc).toList()
      ///para no crear un indice compuesto en firestore
        ..sort((a, b) => b.creadoEn.compareTo(a.creadoEn)));

///un solo reporte en timepo real, si moderador cambia estado, ciud lo ve al instante
  Stream<Reporte?> porId(String id) => _reportes
      .doc(id)
      .snapshots(includeMetadataChanges: true)
      .map((d) => d.exists ? Reporte.fromDoc(d) : null);

///reportes publicos a menos de 1km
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
///revisamos si el usuario ya voto para no duplicados
  Future<bool> yaApoyo(String reporteId, String uid) async {
    final doc = await _reportes.doc(reporteId).collection('apoyos').doc(uid).get();
    return doc.exists;
  }
///en un mismo lote, registramos el usuario en la subcoleccion y suma 1 a afectados
  void apoyar(String reporteId, String uid) {
    final lote = _db.batch();
    lote.set(_reportes.doc(reporteId).collection('apoyos').doc(uid), {'fecha': Timestamp.now()});
                                        /// suma en el servidor, asi no se pierden votos al mismo tiempo
    lote.update(_reportes.doc(reporteId), {'afectados': FieldValue.increment(1)});
    lote.commit().catchError((Object e) {
      debugPrint('No se pudo registrar el apoyo: $e');
    });
  }
///los 300 reportes mas recientes para la lista del panel
  Stream<List<Reporte>> todos() => _reportes
      .orderBy('creadoEn', descending: true)
      .limit(300)
      .snapshots()
      .map((s) => s.docs.map(Reporte.fromDoc).toList());

///arma los que el estado necesita, estado nuevo, si es publico, la fecha, evento nuevo en el hist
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

///los reportes del usuario con sesion, si no hay entregamos lista vacia 
final misReportesProvider = StreamProvider<List<Reporte>>((ref) {
  final usuario = ref.watch(sesionProvider).value;
  if (usuario == null) return Stream.value(const []);
  return ref.watch(reportesRepositoryProvider).misReportes(usuario.uid);
});

///un reporte por id, para el detalle
final reporteProvider = StreamProvider.family<Reporte?, String>(
  (ref, id) => ref.watch(reportesRepositoryProvider).porId(id),
);