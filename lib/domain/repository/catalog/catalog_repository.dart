import 'package:recetas/domain/model/catalog/models.dart';

/// Contrato de dominio para consultar catálogo de productos, recetas, insumos y tasa USD.
abstract class CatalogRepository {
  /// Emite una señal cuando cambia algún insumo o receta del catálogo.
  Stream<void> get watchChanges;

  Future<List<ProductWithStock>> getProductsWithHomeStock();

  Future<List<RecipeVersionSummary>> getVersionsForProduct(String productId);

  Future<RecipeVersionDetail?> getVersionDetail(String versionId);

  Future<List<Supply>> getAllSupplies();

  Future<ExchangeRate?> getLatestUsdRate();

  Future<RecipeVersionSummary> cloneVersionWithNote({
    required String baseVersionId,
    required String changeNote,
  });

  Future<double?> getLastPurchaseQuantity(String supplyId);

  /// Sitios donde compró, primero el más reciente.
  Future<List<String>> getPurchasePlaces();

  /// Dónde está más barato hoy cada insumo (`supplyId → precio`), solo de los
  /// que se puede decir. Ver [PlaceComparison].
  Future<Map<String, PlacePrice>> getCheapestPlaces();

  Future<SupplyRecipeImpact?> getRecipeImpactForSupply({
    required String supplyId,
    required int newUnitPriceCup,
  });

  Future<Supply> createSupply({
    required String name,
    required String buyUnit,
    required int initialPriceCup,
  });

  Future<RecordedSupplyPurchase> recordSupplyPurchase(
    SupplyPurchaseDraft draft,
  );

  Future<void> undoSupplyPurchase(RecordedSupplyPurchase record);

  Future<List<ExchangeRate>> getExchangeRateHistory({int limit = 6});

  Future<ExchangeRate> saveExchangeRate(int rateCupPerUsd);

  Future<List<VersionPricingOption>> getAllVersionPricingOptions();

  Future<void> updateProductDefaultPrice({
    required String productId,
    required int priceCup,
  });

  /// Anota cuánto se trabaja en una tanda; 0 lo borra. No crea otra versión: no
  /// cambia la receta, y cada tanda guarda su propio tiempo.
  Future<void> updateVersionWorkMinutes({
    required String versionId,
    required int minutes,
  });

  Future<List<RecipeBookItem>> getRecipeBook();

  Future<RecipeBookItem?> getRecipeBookItem(String productId);

  Future<Product?> getProductById(String productId);

  Future<Product> saveProduct(ProductDraft draft);

  Future<VersionFullStats?> getVersionFullStats(String versionId);

  Future<List<VersionFullStats>> getMultipleVersionFullStats(
    List<String> versionIds,
  );

  Future<RecipeVersionSummary> saveRecipeVersion(
    RecipeVersionDraft draft, {
    bool forceNewVersion = false,
  });

  /// Guarda en una sola operación una receta que llegó de fuera, con lo nuevo
  /// que necesita, y devuelve el id de su versión.
  Future<String> saveImportedRecipe(RecipeImportDraft draft);

  /// Borra una versión solo si no tiene tandas y no es la única del producto.
  Future<DeleteRecipeVersionResult> deleteRecipeVersion(String versionId);

  /// Equivalencias ligeras por insumo (`recipeUnit → unitsPerBuyUnit`).
  Future<Map<String, Map<String, double>>> getConversionsBySupplyIds(
    List<String> supplyIds,
  );

  Future<SupplyDetail?> getSupplyDetail(String supplyId);

  Future<Supply> saveSupply(SupplyDraft draft);

  Future<void> updateSupplyMinStock({
    required String supplyId,
    required double minStock,
  });

  Future<StockCountResult> recordStockCount(StockCountDraft draft);

  Future<List<ShoppingListItem>> getShoppingList();

  Future<List<BatchStockPreviewLine>> getBatchStockPreview({
    required String versionId,
    required double multiplier,
  });

  Future<Map<String, List<SupplyBatchCapacity>>> getAllSupplyBatchCapacities();

  void dispose();
}
