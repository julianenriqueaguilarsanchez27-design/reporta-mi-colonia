import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reportamicolonia/domain/personal.dart';

class AuthRepository {
  AuthRepository(this._auth, this._db);

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

/**canal para avisar cada incio de sesion o cierre, lo escuchan las pantallas y cambian los roles entre login y panel */
  Stream<User?> cambiosDeSesion() => _auth.authStateChanges();
/**quien esta conectado ahora */
  User? get usuarioActual => _auth.currentUser;

/**si hay un usuario anm guardado en el cel lo reutiliza si no crea uno nuevo */
  Future<User> entrarComoAnonimo() async {
    final actual = _auth.currentUser;
    if (actual != null) return actual;
    final credencial = await _auth.signInAnonymously();
    return credencial.user!;
  }
/**login personal del municipio */
  Future<void> entrarConCorreo(String correo, String contrasena) =>
      _auth.signInWithEmailAndPassword(email: correo.trim(), password: contrasena);

  Future<void> salir() => _auth.signOut();

/**buscamos en firestone el doc personal/{uid}, si existe devolvemos personal si no null */
  Future<Personal?> obtenerPersonal(String uid) async {
    final doc = await _db.collection('personal').doc(uid).get();
    final datos = doc.data();
    if (datos == null) return null;
    return Personal.fromMap(uid, datos);
  }
}

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(FirebaseAuth.instance, FirebaseFirestore.instance),
);

final sesionProvider = StreamProvider<User?>(
  (ref) => ref.watch(authRepositoryProvider).cambiosDeSesion(),
);

final inicioAnonimoProvider = FutureProvider<User>(
  (ref) => ref.watch(authRepositoryProvider).entrarComoAnonimo(),
);

final personalProvider = FutureProvider<Personal?>((ref) async {
  final usuario = ref.watch(sesionProvider).value;
  if (usuario == null || usuario.isAnonymous) return null;
  return ref.watch(authRepositoryProvider).obtenerPersonal(usuario.uid);
});