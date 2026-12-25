import 'package:recetas/domain/model/catalog/recipe_book_models.dart';
import 'package:recetas/domain/model/catalog/recipe_version.dart';
import 'package:recetas/domain/model/catalog/supply.dart';

/// Receta que llega de fuera (archivo, enlace, texto o búsqueda), todavía sin
/// relación con los insumos propios. Lo que la fuente no diga va en `null` y se
/// pregunta en la revisión: nunca se inventa.
class ImportedRecipe {
  const ImportedRecipe({
    required this.name,
    this.title,
    this.unitName,
    this.shelfLifeDays,
    this.expectedYield,
    required this.ingredients,
    this.stages = const [],
    this.photoPath,
    this.preparationNotes,
    this.sourceUrl,
    this.workMinutes,
    this.unsureYieldText,
  });

  final String name;

  /// Nombre de la versión (p. ej. «Más manteca»).
  final String? title;
  final String? unitName;
  final int? shelfLifeDays;
  final int? expectedYield;

  /// Lo que decía la fuente si [expectedYield] no son unidades seguras (p. ej.
  /// «4 porciones»): hay que confirmarlo, porque de ahí sale el costo de cada una.
  final String? unsureYieldText;
  final List<ImportedIngredient> ingredients;
  final List<RecipeStage> stages;

  /// Foto en un archivo temporal; se copia a las propias solo al guardar.
  final String? photoPath;

  /// Cómo se hace, en texto libre.
  final String? preparationNotes;

  /// Página de donde salió.
  final String? sourceUrl;

  /// Minutos de trabajo de una tanda, sin contar el horno.
  final int? workMinutes;
}

/// Ingrediente tal como vino. [unit] solo puede ser una de
/// `UnitConverter.recipeUnits`; si la fuente usa otra, va `null` y
/// [originalText] conserva lo que decía.
class ImportedIngredient {
  const ImportedIngredient({
    required this.name,
    this.quantity,
    this.unit,
    required this.originalText,
    this.buyUnit,
    this.unitsPerBuyUnit,
    this.isInterpreted = false,
  });

  final String name;
  final double? quantity;
  final String? unit;
  final String originalText;

  /// Unidad en que lo compra quien mandó la receta.
  final String? buyUnit;

  /// Medida propia de quien la mandó: 1 [buyUnit] = N [unit].
  final double? unitsPerBuyUnit;

  /// La cantidad se convirtió, se sumó o se eligió entre varias: la revisión
  /// enseña también [originalText].
  final bool isInterpreted;
}

/// Todo lo que hay que guardar, de una sola vez, al aceptar una receta.
class RecipeImportDraft {
  const RecipeImportDraft({
    this.newProduct,
    this.photoPath,
    required this.version,
    required this.newSupplies,
    required this.newConversions,
  });

  /// `null` si entra como otra versión del producto de [version].
  final ProductDraft? newProduct;

  /// Foto temporal del producto nuevo.
  final String? photoPath;

  /// Sus ingredientes apuntan a un insumo existente o a una clave de
  /// [newSupplies].
  final RecipeVersionDraft version;
  final Map<String, SupplyDraft> newSupplies;

  /// Equivalencias que faltaban en insumos existentes, por id de insumo.
  final Map<String, List<SupplyConversionDraft>> newConversions;
}
