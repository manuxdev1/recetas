import 'package:recetas/data/model/batch/models.dart';

/// Contrato de acceso a datos SQLite para «Voy a hornear».
abstract class BakePlanDt {
  /// Primero lo que tiene día, del más próximo al más lejano.
  Future<List<BakePlanItemDto>> fetchItems();

  /// Los guarda todos o ninguno.
  Future<void> insertItems(List<BakePlanItemDraftDto> drafts);

  Future<void> updateItem(String itemId, BakePlanItemDraftDto draft);

  Future<void> deleteItem(String itemId);

  /// Por producto: lo que queda de cada tanda terminada, lo vendido desde
  /// [sinceMs] sin contar los encargos, y lo que está en el horno o sin revisar.
  Future<Map<String, ProductMovementDto>> fetchMovements({
    required int sinceMs,
  });
}
