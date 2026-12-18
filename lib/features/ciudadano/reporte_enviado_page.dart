import 'package:flutter/material.dart';
import 'package:reportamicolonia/features/ciudadano/mis_reportes_page.dart';

class ReporteEnviadoPage extends StatelessWidget {
  const ReporteEnviadoPage({super.key, required this.folio});

  final String folio;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              const Icon(Icons.check_circle, size: 96, color: Colors.green),
              const SizedBox(height: 16),
              Text('¡Reporte registrado!', textAlign: TextAlign.center, style: tema.textTheme.headlineSmall),
              const SizedBox(height: 16),
              const Text('Tu folio es', textAlign: TextAlign.center),
              SelectableText(
                folio,
                textAlign: TextAlign.center,
                style: tema.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              const Text(
                'Guárdalo para dar seguimiento. Si no tienes señal, el reporte se enviará solo cuando vuelva la conexión.',
                textAlign: TextAlign.center,
              ),
              const Spacer(),
              FilledButton(
                onPressed: () => Navigator.of(context).pushReplacement(
                  MaterialPageRoute(builder: (_) => const MisReportesPage()),
                ),
                child: const Text('Ver mis reportes'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Volver al inicio'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}