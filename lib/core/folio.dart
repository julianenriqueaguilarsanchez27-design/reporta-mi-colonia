///generamos folio
import 'package:intl/intl.dart';

String generarFolio(String idDocumento, DateTime fecha) {
//26-12-17 ejemp
  final dia = DateFormat('yyMMdd').format(fecha);
  ///primeros 5 caract del id que firestone genera para el documento, se crea en el cel sin internet
  final sufijo = idDocumento.substring(0, 5).toUpperCase();
  return 'RMC-$dia-$sufijo';
}