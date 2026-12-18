
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:reportamicolonia/domain/categoria.dart';
import 'package:reportamicolonia/domain/departamento.dart';
import 'package:reportamicolonia/domain/estado_reporte.dart';
              ///1-2   3-9   >=10
enum Prioridad { baja, media, alta }

class EventoHistorial {
  ///cada cambio de estado queda registrado con fecha y una nota opcional
  const EventoHistorial({required this.estado, required this.fecha, this.nota});

  final EstadoReporte estado;
  final DateTime fecha;
  final String? nota;

///convertimos a formato de firestore
  Map<String, dynamic> toMap() => {
        'estado': estado.name,
        'fecha': Timestamp.fromDate(fecha),
        ///solo agregamos campo solo si hay nota
        if (nota != null && nota!.isNotEmpty) 'nota': nota,
      };

  factory EventoHistorial.fromMap(Map<String, dynamic> m) => EventoHistorial(
        estado: EstadoReporte.desdeNombre(m['estado'] as String?),
        fecha: (m['fecha'] as Timestamp?)?.toDate() ?? DateTime.now(),
        nota: m['nota'] as String?,
      );
}


class Reporte {
  const Reporte({
    required this.id,
    required this.folio,
    required this.categoria,
    required this.descripcion,
    required this.referencia,
    required this.latitud,
    required this.longitud,
    required this.fotoId,
    required this.autorUid,
    required this.estado,
    required this.departamento,
    required this.afectados,
    required this.motivoRechazo,
    required this.evidenciaFotoId,
    required this.creadoEn,
    required this.actualizadoEn,
    required this.historial,
    required this.pendienteDeEnvio,
  });

  final String id;
  final String folio;
  final Categoria categoria;
  final String descripcion;
  final String referencia;
  final double latitud;
  final double longitud;
  final String fotoId;
  final String autorUid;
  final EstadoReporte estado;
  final Departamento? departamento;
  final int afectados;
  final String? motivoRechazo;
  final String? evidenciaFotoId;
  final DateTime creadoEn;
  final DateTime actualizadoEn;
  final List<EventoHistorial> historial;
  final bool pendienteDeEnvio;

  Prioridad get prioridad {
    if (afectados >= 10) return Prioridad.alta;
    if (afectados >= 3) return Prioridad.media;
    return Prioridad.baja;
  }

///armamos el objeto a partir del documento
  factory Reporte.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const <String, dynamic>{};
    final posicion = d['posicion'] as Map<String, dynamic>?;
    final punto = posicion?['geopoint'] as GeoPoint?;
    final historial = (d['historial'] as List<dynamic>? ?? const [])
        .map((e) => EventoHistorial.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList()
      ..sort((a, b) => a.fecha.compareTo(b.fecha));

    return Reporte(
      id: doc.id,
      folio: d['folio'] as String? ?? '',
      categoria: Categoria.desdeNombre(d['categoria'] as String?),
      descripcion: d['descripcion'] as String? ?? '',
      referencia: d['referencia'] as String? ?? '',
      latitud: punto?.latitude ?? 0,
      longitud: punto?.longitude ?? 0,
      fotoId: d['fotoId'] as String? ?? '',
      autorUid: d['autorUid'] as String? ?? '',
      estado: EstadoReporte.desdeNombre(d['estado'] as String?),
      departamento: Departamento.desdeNombre(d['departamento'] as String?),
      afectados: (d['afectados'] as num?)?.toInt() ?? 1,
      motivoRechazo: d['motivoRechazo'] as String?,
      evidenciaFotoId: d['evidenciaFotoId'] as String?,
      creadoEn: _fecha(d['creadoEn']),
      actualizadoEn: _fecha(d['actualizadoEn']),
      historial: historial,
      pendienteDeEnvio: doc.metadata.hasPendingWrites,
    );
  }

  static DateTime _fecha(Object? valor) => valor is Timestamp ? valor.toDate() : DateTime.now();
}