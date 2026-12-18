
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

class RostrosService {
  Future<int> contar(String rutaArchivo) async {
    final detector = FaceDetector(
      options: FaceDetectorOptions(performanceMode: FaceDetectorMode.fast, minFaceSize: 0.1),
    );
    try {
      final rostros = await detector.processImage(InputImage.fromFilePath(rutaArchivo));
      return rostros.length;
    } catch (_) {
      return 0;
    } finally {
      await detector.close();
    }
  }
}