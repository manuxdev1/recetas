import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:archive/archive_io.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:recetas/data/datasource/backup/datasources.dart';
import 'package:recetas/data/datasource/catalog/recipe_file_datasource.dart';
import 'package:recetas/data/datasource/device/datasources.dart';
import 'package:recetas/data/model/catalog/models.dart';
import 'package:recetas/domain/model/catalog/models.dart';

/// Implementación de [RecipeFileDt] con un `.zip` común de una o dos entradas.
///
/// Van sin comprimir y al abrir se rechaza cualquier entrada comprimida: así el
/// tamaño del archivo es el tamaño real y nada se puede inflar en memoria.
class RecipeFileImplDt with FileExchange implements RecipeFileDt {
  RecipeFileImplDt({
    Future<Directory> Function() tempDir = getTemporaryDirectory,
  }) : _tempDir = tempDir;

  static const String _photoEntry = 'foto.png';
  static const int _maxFileBytes = 12 * 1024 * 1024;
  static const int _maxRecipeBytes = 256 * 1024;
  static const int _photoSide = 1024;

  /// Más que cualquier cámara de teléfono: por encima, abrirla llenaría la
  /// memoria.
  static const int _maxPhotoPixels = 120 * 1000 * 1000;

  final Future<Directory> Function() _tempDir;

  @override
  Future<Directory> temporaryDir() => _tempDir();

  Future<Directory> _workDir() async =>
      Directory(p.join((await _tempDir()).path, 'recetas_recipe'));

  @override
  Future<String> createFile(RecipeFileDto recipe, {String? photoPath}) async {
    await clearTemp();
    final work = await _workDir();
    await work.create(recursive: true);

    final photo = photoPath == null
        ? null
        : await _cleanPhoto(() => File(photoPath).readAsBytes());
    final archive = Archive()
      ..addFile(
        _entry(
          RecipeFileDt.recipeEntry,
          utf8.encode(jsonEncode(recipe.toJson())),
        ),
      );
    if (photo != null) archive.addFile(_entry(_photoEntry, photo));

    final path = p.join(work.path, recipe.fileName);
    await File(path).writeAsBytes(ZipEncoder().encodeBytes(archive));
    // Mandar algo que el otro teléfono no podría abrir es peor que un error.
    await _read(path);
    return path;
  }

  static ArchiveFile _entry(String name, List<int> bytes) =>
      ArchiveFile.bytes(name, bytes)..compression = CompressionType.none;

  @override
  Future<String?> pickFile() async {
    await clearTemp();
    return pickAnyFile();
  }

  @override
  Future<({RecipeFileDto recipe, String? photoPath})> readFile(
    String path,
  ) async {
    final (recipe, photoBytes) = await _read(path);
    final photo = photoBytes == null
        ? null
        : await _cleanPhoto(() async => photoBytes);
    if (photo == null) return (recipe: recipe, photoPath: null);
    final work = await _workDir();
    await work.create(recursive: true);
    // Nombre distinto cada vez: las imágenes se guardan en caché por ruta y se
    // vería la foto de la receta anterior.
    final photoFile = File(
      p.join(work.path, 'foto_${DateTime.now().microsecondsSinceEpoch}.png'),
    );
    await photoFile.writeAsBytes(photo);
    return (recipe: recipe, photoPath: photoFile.path);
  }

  Future<(RecipeFileDto, Uint8List?)> _read(String path) async {
    const invalid = RecipeFileException(RecipeFileError.invalidFile);
    try {
      await _checkEntries(path);
      final archive = ZipDecoder().decodeBytes(
        await File(path).readAsBytes(),
        verify: true,
      );
      final recipe = RecipeFileDto.fromJson(
        jsonDecode(
          utf8.decode(archive.find(RecipeFileDt.recipeEntry)!.readBytes()!),
        ),
      );
      return (recipe, archive.find(_photoEntry)?.readBytes());
    } on FormatException {
      throw invalid;
    } on RangeError {
      throw invalid;
    } on TypeError {
      throw invalid;
    }
  }

  /// Mira solo el índice del zip, sin abrir su contenido.
  Future<void> _checkEntries(String path) async {
    final input = InputFileStream(path);
    final List<ZipFileHeader> headers;
    try {
      headers = ZipDirectory()
          .headers(input, verify: true, files: false)
          .take(3)
          .toList();
    } finally {
      await input.close();
    }
    final names = {for (final h in headers) h.filename};
    if (!names.contains(RecipeFileDt.recipeEntry)) {
      if (names.contains(BackupDt.manifestEntry)) {
        throw const RecipeFileException(RecipeFileError.backupFile);
      }
      throw const FormatException('No trae una receta');
    }
    final expected =
        names.length == headers.length &&
        names.difference({RecipeFileDt.recipeEntry, _photoEntry}).isEmpty &&
        headers.every(
          (h) =>
              h.compressionMethod == 0 &&
              (h.filename == _photoEntry ||
                  h.uncompressedSize <= _maxRecipeBytes),
        );
    if (!expected || await File(path).length() > _maxFileBytes) {
      throw const FormatException('El archivo trae algo inesperado');
    }
  }

  /// Vuelve a dibujar la foto, más chica. Las del teléfono guardan dentro el
  /// lugar donde se tomaron, y esa dirección no debe salir con la receta.
  static Future<Uint8List?> _cleanPhoto(
    Future<Uint8List> Function() read,
  ) async {
    try {
      final buffer = await ui.ImmutableBuffer.fromUint8List(await read());
      final codec = await ui.instantiateImageCodecWithSize(
        buffer,
        getTargetSize: (width, height) {
          if (width * height > _maxPhotoPixels) {
            throw const FormatException('Foto demasiado grande');
          }
          final scale = min(1.0, _photoSide / max(width, height));
          return ui.TargetImageSize(
            width: max(1, (width * scale).round()),
            height: max(1, (height * scale).round()),
          );
        },
      );
      try {
        final image = (await codec.getNextFrame()).image;
        try {
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          return data?.buffer.asUint8List();
        } finally {
          image.dispose();
        }
      } finally {
        codec.dispose();
      }
    } catch (_) {
      // Sin foto la receta sirve igual.
      return null;
    }
  }

  @override
  Future<void> clearTemp() async {
    final work = await _workDir();
    if (await work.exists()) await work.delete(recursive: true);
    await deletePickedCopy();
  }
}
