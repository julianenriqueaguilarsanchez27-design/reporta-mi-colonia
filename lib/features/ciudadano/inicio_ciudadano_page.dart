import 'package:flutter/material.dart';

class InicioCiudadanoPage extends StatelessWidget {
  const InicioCiudadanoPage({super.key, required this.uid});

  final String uid;

  void _proximamente(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Disponible en la siguiente fase')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Reporta Mi Colonia')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Hola, vecino', style: tema.textTheme.headlineMedium),
              const SizedBox(height: 8),
              Text(
                '¿Viste un bache, una lámpara fundida, basura o una fuga? Repórtalo en menos de un minuto.',
                style: tema.textTheme.bodyLarge,
              ),
              const Spacer(),
              FilledButton.icon(
                onPressed: () => _proximamente(context),
                icon: const Icon(Icons.add_a_photo),
                label: const Text('Reportar un problema'),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () => _proximamente(context),
                icon: const Icon(Icons.list_alt),
                label: const Text('Mis reportes'),
              ),
              const SizedBox(height: 24),
              Text(
                'Usuario anónimo: ${uid.substring(0, 8)}',
                textAlign: TextAlign.center,
                style: tema.textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}