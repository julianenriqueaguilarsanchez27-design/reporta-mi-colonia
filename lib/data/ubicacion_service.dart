
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';



class UbicacionException implements Exception {
///error propio
  const UbicacionException(this.mensaje);

  final String mensaje;
}

class UbicacionService {
  Future<Position> obtener() async {
    ///gps activo?
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const UbicacionException('Activa la ubicación (GPS) de tu teléfono.');
    }
    ///checar permisos de ubicacion
    var permiso = await Geolocator.checkPermission();
    if (permiso == LocationPermission.denied) {
      permiso = await Geolocator.requestPermission();
    }
    if (permiso == LocationPermission.denied) {
      throw const UbicacionException('Necesitamos tu ubicación para marcar dónde está el problema.');
    }
    ///la app explica donde activarlo, usuario selecciono no volver a preguntar
    if (permiso == LocationPermission.deniedForever) {
      throw const UbicacionException(
        'El permiso de ubicación está bloqueado. Actívalo en Ajustes > Apps > Reporta Mi Colonia > Permisos.',
      );
    }
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
    } on TimeoutException {
      final ultima = await Geolocator.getLastKnownPosition();
      if (ultima != null) return ultima;
      throw const UbicacionException(
        'No se pudo obtener tu ubicación. Mueve el mapa hasta el lugar del problema.',
      );
    }
  }
}

final ubicacionServiceProvider = Provider<UbicacionService>((ref) => UbicacionService());