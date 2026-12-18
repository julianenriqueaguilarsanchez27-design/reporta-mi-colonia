///pezas visuales compartidas por la app y el panel
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:reportamicolonia/domain/estado_reporte.dart';

///colores para cambio de estado
Color colorEstado(EstadoReporte estado) => switch (estado) {
      EstadoReporte.recibido => Colors.blueGrey,
      EstadoReporte.enRevision => Colors.blue,
      EstadoReporte.asignado => Colors.deepPurple,
      EstadoReporte.enProceso => Colors.orange,
      EstadoReporte.resuelto => Colors.green,
      EstadoReporte.rechazado => Colors.red,
    };

String formatoFecha(DateTime fecha) =>
    DateFormat("d 'de' MMMM yyyy, HH:mm", 'es_MX').format(fecha);

class EstadoChip extends StatelessWidget {
  const EstadoChip({super.key, required this.estado});

  final EstadoReporte estado;

  @override
  Widget build(BuildContext context) {
    final color = colorEstado(estado);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color),
      ),
      child: Text(
        estado.etiqueta,
        style: TextStyle(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}