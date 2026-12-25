import 'package:recetas/domain/model/catalog/preparation_notes.dart';
import 'package:recetas/domain/model/catalog/supply_matcher.dart';

/// Cuántos salen según la fuente («24 galletas», «4 porciones»).
class RecipeYield {
  const RecipeYield._(this.count, {this.unitName, this.unsureText});

  final int count;

  /// Una de las formas de vender de la app, solo si la fuente la dice.
  final String? unitName;

  /// Lo que decía la fuente cuando no cuenta unidades seguras: porciones, un
  /// rango o un número pelado.
  final String? unsureText;

  static const int _max = 9999;

  static final RegExp _pattern = RegExp(
    r'(?<![\d.,/])(\d{1,5})(?![\d.,/]*\d)(?:\s*(?:-|–|a|o|y)\s*(\d{1,5}))?'
    r'\s*(docenas?)?\s*(?:de\s+)?([a-z]+)?',
  );
  static final RegExp _servings = RegExp(
    r'^(?:persona|comensal|porcion|racion|servicio|invitado|plato)',
  );

  /// Medidas: «para 1 kg de harina» no dice cuántos salen.
  static final RegExp _measures = RegExp(
    r'^(?:g|gr|grs|gramos?|kg|kilos?|ml|cl|l|lts?|litros?|lbs?|libras?|oz|'
    r'onzas?|tazas?|cda|cucharad\w*|mins?|minutos?|h|horas?|dias?|cm|'
    r'centimetros?|grados?|moldes?)$',
  );

  static RecipeYield? parse(String text) {
    final original = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (original.length > 200) return null;
    final plain = plainText(original);
    for (final match in _pattern.allMatches(plain)) {
      final noun = match[4];
      if (noun != null && _measures.hasMatch(noun)) continue;
      final dozen = match[3] == null ? 1 : 12;
      final count = int.parse(match[1]!) * dozen;
      if (count < 1 || count > _max) continue;
      final label = RegExp(
        r'\b(?:porciones|raciones|personas|comensales)\b',
      ).hasMatch(plain);
      final servings = label || (noun != null && _servings.hasMatch(noun));
      final counted = (noun != null || dozen > 1) && !servings;
      final sure = counted && match[2] == null && count > 1;
      return RecipeYield._(
        count,
        unitName: !counted || count < 2
            ? null
            : switch (noun) {
                'rebanada' || 'rebanadas' => 'rebanada',
                'paquete' || 'paquetes' => 'paquete',
                _ => 'unidad',
              },
        unsureText: sure ? null : cutText(original, 60),
      );
    }
    return null;
  }
}
