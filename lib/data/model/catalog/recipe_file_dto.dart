import 'package:recetas/data/model/catalog/recipe_book_dto.dart';
import 'package:recetas/data/model/catalog/recipe_version_dto.dart';
import 'package:recetas/data/model/catalog/supply_detail_dtos.dart';
import 'package:recetas/domain/model/catalog/models.dart';

/// DTO de `receta.json`. Solo lleva lo necesario para hacer la receta: nunca
/// precios, costos, ventas, almacén, notas de calidad ni ids.
class RecipeFileDto {
  const RecipeFileDto({
    required this.name,
    this.title,
    this.unitName,
    this.shelfLifeDays,
    this.expectedYield,
    required this.ingredients,
    required this.stages,
    this.preparationNotes,
    this.sourceUrl,
    this.workMinutes,
  });

  /// Recorta lo que pase de los límites que después exige [fromJson].
  factory RecipeFileDto.fromVersion(VersionFullStatsDto version) =>
      RecipeFileDto(
        name: _cut(version.product.name, _maxText),
        title: _cut(version.summary.title, _maxText),
        unitName: _cut(version.product.unitName, _maxShortText),
        shelfLifeDays: version.product.shelfLifeDays.clamp(1, _maxDays),
        expectedYield: version.summary.expectedYield.clamp(1, _maxYield),
        ingredients: [
          for (final row in version.ingredients)
            RecipeFileIngredientDto.fromRow(row),
        ],
        stages: [
          for (final (index, stage) in version.stages.indexed)
            RecipeStageDto(
              index: index + 1,
              name: _cut(stage.name, _maxText),
              temperatureNote: _cut(stage.temperatureNote, _maxShortText),
              minutes: stage.minutes.clamp(0, _maxMinutes),
            ),
        ],
        preparationNotes: PreparationNotes.clean(
          version.summary.preparationNotes,
        ),
        sourceUrl: _link(version.summary.sourceUrl),
        workMinutes: version.summary.workMinutes?.clamp(1, _maxMinutes),
      );

  /// Lanza [FormatException] o [TypeError] si no es una receta nuestra sana, y
  /// [RecipeFileException] si es de una versión más nueva.
  factory RecipeFileDto.fromJson(Object? json) {
    if (json is! Map<String, Object?> ||
        json['app'] != _appMarker ||
        json['kind'] != _kind) {
      throw const FormatException('No es una receta de Recetas');
    }
    if (json['formatVersion']! as int > _formatVersion) {
      throw const RecipeFileException(RecipeFileError.newerVersion);
    }
    final ingredients = json['ingredients']! as List<Object?>;
    final stages = json['stages'] as List<Object?>? ?? const [];
    if (ingredients.isEmpty ||
        ingredients.length > _maxIngredients ||
        stages.length > _maxStages) {
      throw const FormatException('Cantidad de renglones fuera de límite');
    }
    return RecipeFileDto(
      name: _text(json['name'], _maxText)!,
      title: _text(json['title'], _maxText),
      unitName: _text(json['unitName'], _maxShortText),
      shelfLifeDays: _int(json['shelfLifeDays'], 1, _maxDays),
      expectedYield: _int(json['expectedYield'], 1, _maxYield),
      ingredients: [
        for (final item in ingredients)
          RecipeFileIngredientDto.fromJson(item! as Map<String, Object?>),
      ],
      stages: [
        for (final (index, item) in stages.indexed)
          _stageFromJson(index + 1, item! as Map<String, Object?>),
      ],
      preparationNotes: _notes(json['preparation']),
      sourceUrl: _link(json['sourceUrl']),
      workMinutes: _int(json['workMinutes'], 1, _maxMinutes),
    );
  }

  static const String _appMarker = 'recetas';
  static const String _kind = 'recipe';
  static const int _formatVersion = 1;

  static const int _maxText = 120;
  static const int _maxShortText = 60;
  static const int _maxIngredients = 200;
  static const int _maxStages = 30;
  static const int _maxDays = 365;
  static const int _maxYield = 9999;
  static const int _maxMinutes = 24 * 60;
  static const double _maxAmount = 1000000;

  final String name;
  final String? title;
  final String? unitName;
  final int? shelfLifeDays;
  final int? expectedYield;
  final List<RecipeFileIngredientDto> ingredients;
  final List<RecipeStageDto> stages;
  final String? preparationNotes;
  final String? sourceUrl;

  /// Lo que se trabaja en una tanda. Cuánto vale esa hora es cosa de cada quien
  /// y no viaja.
  final int? workMinutes;

  /// Nombre del archivo, p. ej. `receta-polvorones.zip`.
  String get fileName {
    final slug = plainText(
      name,
    ).replaceAll(RegExp('[^a-z0-9]+'), '-').replaceAll(RegExp(r'^-+|-+$'), '');
    final short = slug.length > 40 ? slug.substring(0, 40) : slug;
    return short.isEmpty ? 'receta.zip' : 'receta-$short.zip';
  }

  Map<String, Object?> toJson() => {
    'app': _appMarker,
    'kind': _kind,
    'formatVersion': _formatVersion,
    'name': name,
    'title': ?title,
    'unitName': ?unitName,
    'shelfLifeDays': ?shelfLifeDays,
    'expectedYield': ?expectedYield,
    'ingredients': [for (final i in ingredients) i.toJson()],
    'stages': [
      for (final s in stages)
        {
          'name': s.name,
          'temperatureNote': s.temperatureNote,
          'minutes': s.minutes,
        },
    ],
    'preparation': ?preparationNotes,
    'sourceUrl': ?sourceUrl,
    'workMinutes': ?workMinutes,
  };

  ImportedRecipe toDomain({String? photoPath}) => ImportedRecipe(
    name: name,
    title: title,
    unitName: unitName,
    shelfLifeDays: shelfLifeDays,
    expectedYield: expectedYield,
    ingredients: [for (final i in ingredients) i.toDomain()],
    stages: [for (final s in stages) s.toDomain()],
    photoPath: photoPath,
    preparationNotes: preparationNotes,
    sourceUrl: sourceUrl,
    workMinutes: workMinutes,
  );

  static RecipeStageDto _stageFromJson(int index, Map<String, Object?> json) =>
      RecipeStageDto(
        index: index,
        name: _text(json['name'], _maxText) ?? '',
        temperatureNote: _text(json['temperatureNote'], _maxShortText) ?? '',
        minutes: _int(json['minutes'], 0, _maxMinutes) ?? 0,
      );

  static String _clean(String text) =>
      text.replaceAll(RegExp(r'\s+'), ' ').trim();

  static String _cut(String text, int max) =>
      String.fromCharCodes(_clean(text).runes.take(max)).trim();

  /// Texto limpio, o `null` si no vino.
  static String? _text(Object? value, int max) {
    if (value == null) return null;
    final text = _clean(value as String);
    if (text.runes.length > max) throw const FormatException('Texto muy largo');
    return text.isEmpty ? null : text;
  }

  static String? _notes(Object? value) {
    if (value == null) return null;
    final text = value as String;
    if (text.runes.length > PreparationNotes.maxLength) {
      throw const FormatException('Texto muy largo');
    }
    return PreparationNotes.clean(text);
  }

  /// Un enlace raro no impide abrir la receta: solo se pierde el enlace.
  static String? _link(Object? value) =>
      value is String ? WebLink.parse(value)?.toString() : null;

  static int? _int(Object? value, int min, int max) {
    if (value == null) return null;
    final number = value as int;
    if (number < min || number > max) {
      throw const FormatException('Número fuera de límite');
    }
    return number;
  }

  static double? _amount(Object? value) {
    if (value == null) return null;
    final number = (value as num).toDouble();
    if (!number.isFinite || number <= 0 || number > _maxAmount) {
      throw const FormatException('Cantidad fuera de límite');
    }
    return number;
  }
}

class RecipeFileIngredientDto {
  const RecipeFileIngredientDto({
    required this.name,
    this.quantity,
    this.unit,
    this.buyUnit,
    this.unitsPerBuyUnit,
  });

  factory RecipeFileIngredientDto.fromRow(RawRecipeIngredientRowDto row) {
    // «1 taza» puede medir distinto en cada casa: viaja la medida propia de esa
    // unidad, que sin su unidad de compra no diría nada.
    final own = row.customConversions?[row.unit];
    final hasOwn = own != null && own > 0;
    return RecipeFileIngredientDto(
      name: RecipeFileDto._cut(row.supplyName, RecipeFileDto._maxText),
      quantity: row.quantity > 0 ? row.quantity : null,
      unit: row.unit,
      buyUnit: row.supplyBuyUnit,
      unitsPerBuyUnit: hasOwn ? own : null,
    );
  }

  factory RecipeFileIngredientDto.fromJson(Map<String, Object?> json) =>
      RecipeFileIngredientDto(
        name: RecipeFileDto._text(json['name'], RecipeFileDto._maxText)!,
        quantity: RecipeFileDto._amount(json['quantity']),
        unit: RecipeFileDto._text(json['unit'], RecipeFileDto._maxShortText),
        buyUnit: RecipeFileDto._text(
          json['buyUnit'],
          RecipeFileDto._maxShortText,
        ),
        unitsPerBuyUnit: RecipeFileDto._amount(json['unitsPerBuyUnit']),
      );

  final String name;
  final double? quantity;
  final String? unit;
  final String? buyUnit;

  /// Medida propia de quien la manda: 1 [buyUnit] = N [unit].
  final double? unitsPerBuyUnit;

  Map<String, Object?> toJson() => {
    'name': name,
    'quantity': ?quantity,
    'unit': ?unit,
    'buyUnit': ?buyUnit,
    'unitsPerBuyUnit': ?unitsPerBuyUnit,
  };

  ImportedIngredient toDomain() {
    final amount = quantity;
    final whole = amount != null && amount == amount.roundToDouble();
    return ImportedIngredient(
      name: name,
      quantity: amount,
      unit: UnitConverter.recipeUnits.contains(unit) ? unit : null,
      originalText: [
        if (amount != null) '${whole ? amount.toInt() : amount}',
        ?unit,
        name,
      ].join(' '),
      buyUnit: UnitConverter.buyUnits.contains(buyUnit) ? buyUnit : null,
      unitsPerBuyUnit: unitsPerBuyUnit,
    );
  }
}

/// DTO de todo lo que se guarda junto al aceptar una receta de fuera.
class RecipeImportDraftDto {
  const RecipeImportDraftDto({
    this.newProduct,
    required this.version,
    required this.newSupplies,
    required this.newConversions,
  });

  factory RecipeImportDraftDto.fromDomain(
    RecipeImportDraft draft, {
    String? photoKey,
  }) {
    final product = draft.newProduct;
    return RecipeImportDraftDto(
      newProduct: product == null
          ? null
          : ProductDraftDto(
              name: product.name,
              photoKey: photoKey,
              unitName: product.unitName,
              shelfLifeDays: product.shelfLifeDays,
              defaultPriceCup: product.defaultPriceCup,
            ),
      version: RecipeVersionDraftDto.fromDomain(draft.version),
      newSupplies: {
        for (final MapEntry(:key, :value) in draft.newSupplies.entries)
          key: SupplyDraftDto.fromDomain(value),
      },
      newConversions: {
        for (final MapEntry(:key, :value) in draft.newConversions.entries)
          key: value.map(SupplyConversionDraftDto.fromDomain).toList(),
      },
    );
  }

  final ProductDraftDto? newProduct;
  final RecipeVersionDraftDto version;
  final Map<String, SupplyDraftDto> newSupplies;
  final Map<String, List<SupplyConversionDraftDto>> newConversions;
}
