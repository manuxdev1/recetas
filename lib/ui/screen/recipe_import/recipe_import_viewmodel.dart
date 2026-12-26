import 'dart:async';

import 'package:recetas/app/app.router.dart';
import 'package:recetas/domain/model/catalog/models.dart';
import 'package:recetas/domain/repository/catalog/repositories.dart';
import 'package:recetas/ui/base/base.dart';
import 'package:recetas/ui/widgets/widgets.dart';
import 'package:stacked/stacked.dart';

/// Lo primero que falta responder para poder guardar.
enum ImportPending { empty, ingredients, name, sameName }

/// Qué hacer si ya hay un producto con ese nombre.
enum SameNameChoice { newVersion, separate }

/// ViewModel de la revisión de una receta que llega de fuera. No escribe nada
/// hasta [save].
class RecipeImportViewModel extends BaseViewModel with NavigatorMixin {
  RecipeImportViewModel(this._catalog, this._share);

  static const List<String> unitNames = ['unidad', 'rebanada', 'paquete'];

  /// Los mismos valores con que empieza un producto o una receta nueva.
  static const int _defaultYield = 20;
  static const int _defaultShelfLifeDays = 5;

  final CatalogRepository _catalog;
  final RecipeShareRepository _share;

  late final ImportedRecipe recipe;
  RecipeImportReview? _review;
  List<Product> _products = const [];

  late String _name;
  late int _expectedYield;
  late String _unitName;
  late int _shelfLifeDays;
  SameNameChoice? _sameNameChoice;
  AppSaveStatus _saveStatus = AppSaveStatus.idle;
  bool _hasError = false;

  RecipeImportReview? get review => _review;
  String get name => _name;
  int get expectedYield => _expectedYield;
  String get unitName => existing?.unitName ?? _unitName;
  int get shelfLifeDays => _shelfLifeDays;
  SameNameChoice? get sameNameChoice => _sameNameChoice;
  AppSaveStatus get saveStatus => _saveStatus;
  bool get isSaving =>
      _saveStatus == AppSaveStatus.saving || _saveStatus == AppSaveStatus.done;
  @override
  bool get hasError => _hasError;

  /// Producto propio que se llama igual.
  Product? get sameNameProduct {
    for (final product in _products) {
      if (SupplyMatcher.isSameName(product.name, _name)) return product;
    }
    return null;
  }

  /// Producto que recibe la receta como otra versión, si se eligió eso.
  Product? get existing =>
      _sameNameChoice == SameNameChoice.newVersion ? sameNameProduct : null;

  ImportPending? get pending {
    final review = _review;
    if (review == null || review.lines.isEmpty) return ImportPending.empty;
    if (review.pendingCount > 0) return ImportPending.ingredients;
    if (_name.trim().isEmpty) return ImportPending.name;
    if (sameNameProduct != null && _sameNameChoice == null) {
      return ImportPending.sameName;
    }
    return null;
  }

  Future<void> init(ImportedRecipe imported) {
    recipe = imported;
    _name = imported.name;
    _expectedYield = imported.expectedYield ?? _defaultYield;
    _shelfLifeDays = imported.shelfLifeDays ?? _defaultShelfLifeDays;
    _unitName = unitNames.contains(imported.unitName)
        ? imported.unitName!
        : unitNames.first;
    return load();
  }

  Future<void> load() async {
    _hasError = false;
    setBusy(true);
    try {
      final supplies = await _catalog.getAllSupplies();
      final conversions = await _catalog.getConversionsBySupplyIds([
        for (final s in supplies) s.id,
      ]);
      _products = [
        for (final p in await _catalog.getProductsWithHomeStock()) p.product,
      ];
      _review = RecipeImportReview(
        ingredients: recipe.ingredients,
        supplies: supplies,
        conversions: conversions,
      );
    } catch (_) {
      _hasError = true;
    }
    setBusy(false);
  }

  /// Aplica una decisión sobre los ingredientes.
  void edit(void Function(RecipeImportReview review) change) {
    if (isSaving) return;
    change(_review!);
    _changed();
  }

  void setName(String value) {
    final before = sameNameProduct?.id;
    _name = value;
    // La respuesta era sobre otro producto.
    if (sameNameProduct?.id != before) _sameNameChoice = null;
    _changed();
  }

  void setSameNameChoice(SameNameChoice value) {
    _sameNameChoice = value;
    _changed();
  }

  void setExpectedYield(int value) {
    _expectedYield = value;
    _changed();
  }

  void setUnitName(String value) {
    _unitName = value;
    _changed();
  }

  void setShelfLifeDays(int value) {
    _shelfLifeDays = value;
    _changed();
  }

  void _changed() {
    if (!isSaving) _saveStatus = AppSaveStatus.idle;
    notifyListeners();
  }

  Future<void> save(List<RecipeStage> stages) async {
    if (isSaving || pending != null) return;
    _saveStatus = AppSaveStatus.saving;
    notifyListeners();
    final product = existing;
    final String versionId;
    try {
      versionId = await _catalog.saveImportedRecipe(
        _review!.buildDraft(
          newProduct: product != null
              ? null
              : ProductDraft(
                  name: _name.trim(),
                  unitName: _unitName,
                  shelfLifeDays: _shelfLifeDays,
                  defaultPriceCup: 0,
                ),
          photoPath: recipe.photoPath,
          productId: product?.id ?? '',
          // Una página o un texto no traen título: vale el nombre que dejó.
          title: recipe.title ?? _name.trim(),
          expectedYield: _expectedYield,
          stages: stages,
          preparationNotes: recipe.preparationNotes,
          sourceUrl: recipe.sourceUrl,
          workMinutes: recipe.workMinutes,
        ),
      );
    } catch (_) {
      _saveStatus = AppSaveStatus.error;
      notifyListeners();
      return;
    }
    _saveStatus = AppSaveStatus.done;
    notifyListeners();
    // Al volver no debe quedar esta revisión ni de dónde se trajo.
    unawaited(
      navigationService.pushNamedAndRemoveUntil<void>(
        Routes.versionDetailView,
        predicate: (route) => !const {
          Routes.recipeImportView,
          Routes.recipePasteView,
          Routes.recipeSearchView,
        }.contains(route.settings.name),
        arguments: VersionDetailViewArguments(versionId: versionId),
      ),
    );
  }

  void goBack() => navigationService.back();

  @override
  void dispose() {
    unawaited(_share.discard().catchError((_) {}));
    super.dispose();
  }
}
