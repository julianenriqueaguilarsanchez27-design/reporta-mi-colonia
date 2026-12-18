///lista fija de los departamentos del municipio 
enum Departamento {
  obrasPublicas('Obras Públicas'),
  alumbrado('Alumbrado Público'),
  limpia('Limpia'),
  aguaPotable('Agua Potable');

  const Departamento(this.etiqueta);

  final String etiqueta;

  static Departamento? desdeNombre(String? nombre) {
    for (final d in values) {
      if (d.name == nombre) return d;
    }
    return null;
  }
}