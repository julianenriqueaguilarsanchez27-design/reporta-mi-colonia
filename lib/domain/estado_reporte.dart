///estados por los que pasan los reportes
enum EstadoReporte {
  recibido('Recibido', 'Tu reporte llegó y espera revisión.'),
  enRevision('En revisión', 'Fue aprobado y ya es visible para tus vecinos.'),
  asignado('Asignado', 'Se envió al departamento responsable.'),
  enProceso('En proceso', 'El departamento está trabajando en él.'),
  resuelto('Resuelto', 'El problema se solucionó.'),
  rechazado('Rechazado', 'El reporte no procede.');

  const EstadoReporte(this.etiqueta, this.descripcion);

  final String etiqueta;
  final String descripcion;

///decide si los vecinos ven el reporte
  bool get esPublico =>
      this == enRevision || this == asignado || this == enProceso || this == resuelto;

///estados que ya no cambian
  bool get esFinal => this == resuelto || this == rechazado;

  static EstadoReporte desdeNombre(String? nombre) =>
      values.firstWhere((e) => e.name == nombre, orElse: () => EstadoReporte.recibido);
}