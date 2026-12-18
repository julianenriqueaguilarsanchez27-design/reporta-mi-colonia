///tipos de problema que el ciudadano puede reportar
import 'package:flutter/material.dart';
import 'package:reportamicolonia/domain/departamento.dart';

enum Categoria {
  bache('Bache', Icons.warning_amber_rounded, Departamento.obrasPublicas),
  luminaria('Luminaria', Icons.lightbulb_outline, Departamento.alumbrado),
  basura('Basura', Icons.delete_outline, Departamento.limpia),
  fuga('Fuga de agua', Icons.water_drop_outlined, Departamento.aguaPotable),
  otro('Otro', Icons.more_horiz, null);

///cuando el moderador abra reporte el panel pndra este departamento
  const Categoria(this.etiqueta, this.icono, this.departamentoSugerido);

  final String etiqueta;
  final IconData icono;
  final Departamento? departamentoSugerido;


///si recibimos un un valor raro, lo trata como otro
  static Categoria desdeNombre(String? nombre) =>
      values.firstWhere((c) => c.name == nombre, orElse: () => Categoria.otro);
}