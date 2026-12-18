import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reportamicolonia/data/auth_repository.dart';
import 'package:reportamicolonia/features/ciudadano/avisos_estado.dart';
import 'package:reportamicolonia/features/ciudadano/inicio_ciudadano_page.dart';

class CiudadanoGate extends ConsumerWidget {
  const CiudadanoGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inicio = ref.watch(inicioAnonimoProvider);
    return inicio.when(
      data: (usuario) => AvisosEstado(child: InicioCiudadanoPage(uid: usuario.uid)),
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.wifi_off, size: 64),
                const SizedBox(height: 16),
                const Text(
                  'Necesitas internet la primera vez que abres la app.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: () => ref.invalidate(inicioAnonimoProvider),
                  child: const Text('Reintentar'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}