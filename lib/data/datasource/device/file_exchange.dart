import 'dart:io';
import 'dart:math';
import 'dart:ui';

import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';

/// Mandar y recibir archivos `.zip` con las hojas del sistema.
mixin FileExchange {
  /// Carpeta de temporales de la app.
  Future<Directory> temporaryDir();

  /// Copia del archivo elegido que el selector dejó en nuestros temporales.
  String? _pickedTempPath;

  /// `false` si se cerró la hoja del sistema sin elegir destino. [origin] es de
  /// dónde sale la hoja en iPad.
  Future<bool> shareFile(String path, {Rectangle<double>? origin}) async {
    final result = await SharePlus.instance.share(
      ShareParams(
        files: [XFile(path, mimeType: 'application/zip')],
        sharePositionOrigin: origin == null
            ? null
            : Rect.fromLTWH(
                origin.left,
                origin.top,
                origin.width,
                origin.height,
              ),
      ),
    );
    return result.status != ShareResultStatus.dismissed;
  }

  /// Sin filtro de tipo: algunos chats y nubes de Android entregan el zip como
  /// archivo genérico y no se podría elegir. Quien lo lee decide si vale.
  Future<String?> pickAnyFile() async {
    final picked = (await FilePicker.pickFile())?.path;
    if (picked == null) return null;
    // Solo se podrá borrar si es la copia temporal del selector (Android); en
    // cualquier otro lugar podría ser el archivo original del usuario.
    if (p.isWithin((await temporaryDir()).path, picked)) {
      _pickedTempPath = picked;
    }
    return picked;
  }

  Future<void> deletePickedCopy() async {
    final picked = _pickedTempPath;
    _pickedTempPath = null;
    if (picked != null && await File(picked).exists()) {
      await File(picked).delete();
    }
  }
}
