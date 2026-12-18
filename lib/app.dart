import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:reportamicolonia/core/theme.dart';
import 'package:reportamicolonia/features/ciudadano/ciudadano_gate.dart';
import 'package:reportamicolonia/features/panel/panel_gate.dart';

class ReportaApp extends StatelessWidget {
  const ReportaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Reporta Mi Colonia',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.claro(),
      darkTheme: AppTheme.oscuro(),
      home: kIsWeb ? const PanelGate() : const CiudadanoGate(),
    );
  }
}