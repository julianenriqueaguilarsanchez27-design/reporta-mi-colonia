///form acceso personal municipio
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reportamicolonia/data/auth_repository.dart';


class LoginPanelPage extends ConsumerStatefulWidget {
  const LoginPanelPage({super.key});

  @override
  ConsumerState<LoginPanelPage> createState() => _LoginPanelPageState();
}

class _LoginPanelPageState extends ConsumerState<LoginPanelPage> {
  final _form = GlobalKey<FormState>();
  final _correo = TextEditingController();
  final _contrasena = TextEditingController();
  bool _enviando = false;
  String? _error;

  @override
  ///liberamos controllers, cerramos, para no dejar mem ocupada
  void dispose() {
    _correo.dispose();
    _contrasena.dispose();
    super.dispose();
  }

  String _traducir(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
        return 'Correo o contraseña incorrectos.';
      case 'invalid-email':
        return 'El correo no tiene un formato válido.';
      case 'too-many-requests':
        return 'Demasiados intentos. Espera unos minutos.';
      default:
        return 'No se pudo iniciar sesión (${e.code}).';
    }
  }

  Future<void> _entrar() async {
    ///validamos que no esten vacios los campos
    if (!_form.currentState!.validate()) return;
    setState(() {
      _enviando = true;
      _error = null;
    });
    try {
      ///intentamos iniciar ses, panelgate detecta la sesion nueva y cambia al panel
      await ref.read(authRepositoryProvider).entrarConCorreo(_correo.text, _contrasena.text);
    } on FirebaseAuthException 
    catch (e) {
      setState(() => _error = _traducir(e));
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(Icons.account_balance, size: 56, color: tema.colorScheme.primary),
                  const SizedBox(height: 12),
                  Text('Panel municipal', textAlign: TextAlign.center, style: tema.textTheme.headlineSmall),
                  Text('Reporta Mi Colonia', textAlign: TextAlign.center, style: tema.textTheme.bodyMedium),
                  const SizedBox(height: 32),
                  TextFormField(
                    controller: _correo,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'Correo'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Escribe tu correo' : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _contrasena,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'Contraseña'),
                    validator: (v) => (v == null || v.isEmpty) ? 'Escribe tu contraseña' : null,
                    onFieldSubmitted: (_) => _entrar(),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 16),
                    Text(_error!, style: TextStyle(color: tema.colorScheme.error)),
                  ],
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _enviando ? null : _entrar,
                    child: _enviando
                        ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Text('Entrar'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}