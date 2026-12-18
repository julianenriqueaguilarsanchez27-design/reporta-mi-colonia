///comprimimos las fotos y las guardamos en firestore
import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image/image.dart' as img;

Uint8List _comprimir(Uint8List bytes) {
  ///lee la foto
  final original = img.decodeImage(bytes);
  if (original == null) throw const FormatException('No se pudo leer la imagen');
  ///endereza la foto
  var foto = img.bakeOrientation(original);
  ///si el lado mayor pasa los 1024 la reduce al formato manteniendo la proporcion
  const ladoMaximo = 1024;
  if (foto.width > ladoMaximo || foto.height > ladoMaximo) {
    foto = foto.width >= foto.height
        ? img.copyResize(foto, width: ladoMaximo)
        : img.copyResize(foto, height: ladoMaximo);
  }
  var calidad = 70;
  var jpg = img.encodeJpg(foto, quality: calidad);
  while (jpg.length > 450 * 1024 && calidad > 30) {
    calidad -= 10;
    jpg = img.encodeJpg(foto, quality: calidad);
  }
  return Uint8List.fromList(jpg);
}

class FotosRepository {
  FotosRepository(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _fotos => _db.collection('fotos');

///pedimos a firestone un nuevo id
  String nuevoId() => _fotos.doc().id;

///usamos compute para comprimir en un hilo y para que no se congele la pantalla
  Future<Uint8List> comprimir(Uint8List bytes) => compute(_comprimir, bytes);

///agregamos a un lote, enviamos reporte y foto juntos
  void agregarAlLote(
    WriteBatch lote, {
    required String id,
    required Uint8List jpg,
    required String autorUid,
  }) {
    lote.set(_fotos.doc(id), {
      ///convertimos los byte en texto, firestone solo guarda texto
      'datos': base64Encode(jpg),
      'autorUid': autorUid,
      'creadoEn': Timestamp.now(),
    });
  }

///descargamos la foto y convertimos de texto a bytes para poder mostrarla
  Future<Uint8List?> obtener(String id) async {
    if (id.isEmpty) return null;
    final doc = await _fotos.doc(id).get();
    final datos = doc.data()?['datos'] as String?;
    return datos == null ? null : base64Decode(datos);
  }
}

final fotosRepositoryProvider = Provider<FotosRepository>(
  (ref) => FotosRepository(FirebaseFirestore.instance),
);

///provider que no recibe un parametro, el id de la foto, y guarda en memproa cada foto ya descargada
final fotoProvider = FutureProvider.family<Uint8List?, String>(
  (ref, id) => ref.watch(fotosRepositoryProvider).obtener(id),
);