
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reportamicolonia/data/rostros_stub.dart'
    if (dart.library.io) 'package:reportamicolonia/data/rostros_movil.dart';

export 'package:reportamicolonia/data/rostros_stub.dart'
    if (dart.library.io) 'package:reportamicolonia/data/rostros_movil.dart';

final rostrosServiceProvider = Provider<RostrosService>((ref) => RostrosService());