class Personal {
  const Personal({required this.uid, required this.nombre, required this.rol, this.departamento});

  final String uid;
  final String nombre;
  final String rol;
  final String? departamento;


/**getter para preguntsr en panel */  
bool get esModerador => rol == 'moderador';

/**convertimos lo que llega de firestone ({nombre'ana', 'rol''moderador'}) en un objeto PERSONAL */
  factory Personal.fromMap(String uid, Map<String, dynamic> datos) => Personal(
        uid: uid,
        nombre: datos['nombre'] as String? ?? '',
        rol: datos['rol'] as String? ?? '',
        departamento: datos['departamento'] as String?,
      );
}