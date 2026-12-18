import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reportamicolonia/data/auth_repository.dart';
import 'package:reportamicolonia/features/ciudadano/inicio_ciudadano_page.dart';

///puerta para decdir que pantalla mostrar segun el estado, entra el ciud en anm y dependiendo muestra carga, error o incio
class CiudadanoGate extends ConsumerWidget {
  const CiudadanoGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ///disparamos el inicio anm
    final inicio = ref.watch(inicioAnonimoProvider);
    return inicio.when(
      /// 3 estados posib
      /// }//data aya hay usuario, mostramos inicio y pasamos el uid
      data: (usuario) => InicioCiudadanoPage(uid: usuario.uid),
     ///todavia entrando, mostramos icono
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      ///error, msj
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
                  ///volvemos a intentar cargar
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