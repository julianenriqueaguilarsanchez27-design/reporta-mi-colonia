import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reportamicolonia/data/auth_repository.dart';
import 'package:reportamicolonia/features/panel/login_panel_page.dart';
import 'package:reportamicolonia/features/panel/panel_home_page.dart';

class PanelGate extends ConsumerWidget {
  const PanelGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const cargando = Scaffold(body: Center(child: CircularProgressIndicator()));
    ///revisamos di hay alguien conect al inciar o cerr sesion
    final sesion = ref.watch(sesionProvider);

    return sesion.when(
      loading: () => cargando,
      error: (e, _) => const LoginPanelPage(),
      data: (usuario) {
        if (usuario == null || usuario.isAnonymous) return const LoginPanelPage();
        ///filt 2 hay usuario con correo, dado de alta?
        final personal = ref.watch(personalProvider);
        return personal.when(
          loading: () => cargando,
          error: (e, _) => _SinAcceso(mensaje: 'No se pudo verificar tu cuenta: $e'),
          ///no, error
          data: (p) => p == null
              ? const _SinAcceso(mensaje: 'Esta cuenta no pertenece al personal municipal.')
              ///si, mostramos datos
              : PanelHomePage(personal: p),
        );
      },
    );
  }
}

class _SinAcceso extends ConsumerWidget {
  const _SinAcceso({required this.mensaje});

  final String mensaje;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_outline, size: 64),
              const SizedBox(height: 16),
              Text(mensaje, textAlign: TextAlign.center),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () => ref.read(authRepositoryProvider).salir(),
                child: const Text('Cerrar sesión'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}