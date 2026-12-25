import 'package:recetas/domain/model/batch/models.dart';

/// Contrato de dominio para «Voy a hornear»: un solo plan y lo justo que hay que
/// comprar para hacerlo.
abstract class BakePlanRepository {
  /// Cambió el plan o algo de lo que depende: tandas, recetas, insumos, compras,
  /// ventas o encargos.
  Stream<void> get watchChanges;

  /// Primero lo que tiene día, del más próximo al más lejano.
  Future<List<BakePlanItem>> getItems();

  /// El plan con lo que hay que comprar y lo que falta para los encargos,
  /// calculado con lo que hay en casa ahora.
  Future<BakePlan> getPlan();

  /// Qué conviene hornear hoy según los encargos, lo que se vende y lo que hay,
  /// sin repetir lo que ya está en el plan. No guarda ni cambia nada.
  Future<BakeAdvice> getAdvice();

  /// Los agrega todos o ninguno.
  Future<void> addItems(List<BakePlanItemDraft> drafts);

  Future<void> updateItem(String itemId, BakePlanItemDraft draft);

  Future<void> removeItem(String itemId);

  void dispose();
}
