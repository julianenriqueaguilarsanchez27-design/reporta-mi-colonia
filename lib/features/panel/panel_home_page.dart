
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reportamicolonia/data/auth_repository.dart';
import 'package:reportamicolonia/domain/personal.dart';

class PanelHomePage extends ConsumerWidget {
  const PanelHomePage({super.key, required this.personal});

  final Personal personal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tema = Theme.of(context);
    final rol = personal.esModerador ? 'Moderador' : 'Departamento: ${personal.departamento ?? '-'}';
    return Scaffold(
      appBar: AppBar(
        title: const Text('Panel municipal'),
        actions: [
          TextButton.icon(
            onPressed: () => ref.read(authRepositoryProvider).salir(),
            icon: const Icon(Icons.logout),
            label: const Text('Salir'),
          ),
        ],
      ),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Bienvenido, ${personal.nombre}', style: tema.textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text(rol, style: tema.textTheme.bodyLarge),
            const SizedBox(height: 24),
            const Text('Aquí aparecerán los reportes (fase 5).'),
          ],
        ),
      ),
    );
  }
}