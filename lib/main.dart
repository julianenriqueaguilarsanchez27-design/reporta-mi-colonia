import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:reportamicolonia/app.dart';
import 'package:reportamicolonia/firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  ///solo en android
  if (!kIsWeb) {
    FirebaseFirestore.instance.settings = const Settings(
     ///firestore guarda una copia de los datos en el telefono
      persistenceEnabled: true,
      ///que no borre datos viejos del teléfono para hacer espacio. Así los reportes ya descargados siguen visibles sin internet
      cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    );
  }

  ///carga los nombres de meses y días en español
  await initializeDateFormatting('es_MX');
  runApp(const ProviderScope(child: ReportaApp()));
}