
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reportamicolonia/data/fotos_repository.dart';

class FotoReporte extends ConsumerWidget {
  const FotoReporte({super.key, required this.fotoId, this.altura = 220});

  final String fotoId;
  final double altura;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fondo = Theme.of(context).colorScheme.surfaceContainerHighest;
    final foto = ref.watch(fotoProvider(fotoId));
    final sinFoto = Container(
      color: fondo,
      child: const Center(child: Icon(Icons.image_not_supported_outlined, size: 32)),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: altura,
        width: double.infinity,
        child: foto.when(
          data: (bytes) => bytes == null
              ? sinFoto
              ///dibujamos la imagen desde los bytes que llegaron
              : Image.memory(bytes, fit: BoxFit.cover, gaplessPlayback: true),
          loading: () => Container(
            color: fondo,
            child: const Center(child: CircularProgressIndicator()),
          ),
          error: (e, s) => sinFoto,
        ),
      ),
    );
  }
}