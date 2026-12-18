
import 'package:flutter/material.dart';
import 'package:reportamicolonia/domain/reporte.dart';
import 'package:reportamicolonia/features/comun/estado_estilo.dart';

class HistorialReporte extends StatelessWidget {
  const HistorialReporte({super.key, required this.historial});

  final List<EventoHistorial> historial;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final evento in historial.reversed)
          Padding(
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
          ),
      ],
    );
  }
}