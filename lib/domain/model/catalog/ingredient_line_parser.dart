import 'dart:math';

import 'package:recetas/domain/model/catalog/imported_recipe.dart';
import 'package:recetas/domain/model/catalog/preparation_notes.dart';
import 'package:recetas/domain/model/catalog/supply_matcher.dart';

/// Lee renglones de ingredientes escritos en español («1 ½ taza de azúcar»).
/// Lo que no está claro sale en `null` para que se pregunte en la revisión.
abstract final class IngredientLineParser {
  static const int _maxLine = 300;
  static const int _maxName = 80;
  static const double _maxQuantity = 1000000;

  /// Un número suelto más grande no cuenta piezas: falta la unidad.
  static const int _maxPieces = 50;

  static const Map<String, String> _fractions = {
    '½': '1/2',
    '⅓': '1/3',
    '⅔': '2/3',
    '¼': '1/4',
    '¾': '3/4',
    '⅕': '1/5',
    '⅙': '1/6',
    '⅛': '1/8',
    '⅜': '3/8',
    '⅝': '5/8',
    '⅞': '7/8',
  };

  static final RegExp _fractionChars = RegExp('[½⅓⅔¼¾⅕⅙⅛⅜⅝⅞]');

  /// Viñetas, emojis y casillas delante del texto.
  static final RegExp _leadingJunk = RegExp(
    r'^[^\p{L}\p{N}(½⅓⅔¼¾⅕⅙⅛⅜⅝⅞]+',
    unicode: true,
  );
  static final RegExp _listNumber = RegExp(r'^\d{1,2}\s*(?:\.-|[.)-])\s+');
  static final RegExp _pieceSeparator = RegExp(r'\s*\+\s*|,\s+|\s+[ye]\s+');
  static final RegExp _parenthesis = RegExp(r'\([^()]*\)');
  static final RegExp _nameTail = RegExp(
    r'\s+(?:a temperatura ambiente|y (?:un poco |algo )?m[aá]s\b.*|al? gusto|c/n|cantidad necesaria|opcional|aprox\w*|'
    r'para (?:decorar|espolvorear|engrasar|pintar|adornar|rebozar|untar|'
    r'enharinar|servir|fre[ií]r|amasar|cubrir|estirar|el|la|los|las)\b.*)$',
    caseSensitive: false,
  );
  static final RegExp _nameHead = RegExp(
    r'^(?:(?:m[aá]s|aprox\.?|aproximadamente|cantidad necesaria(?: de)?|opcional|c/[sn](?: de)?|'
    r'del?|la|el|los|las)\s+)+',
    caseSensitive: false,
  );
  static final RegExp _subtitle = RegExp(
    r'^(?:para (?:la|el|los|las|un|una|\w+[aei]r)\b.*|masa|relleno|glaseado|'
    r'decoracion)$',
  );
  static final RegExp _partOfFruit = RegExp(
    r'^(?:(?:el|la) )?(?:ralladura|jugo|zumo|piel|cascara|corteza) de ',
  );

  /// Quita viñetas, numeración y asteriscos de un renglón.
  static String tidy(String line) {
    final text = cutText(line, _maxLine * 2)
        .replaceAll(RegExp('[*_~\u200b-\u200f\ufe0f\ufeff]'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceFirst(_leadingJunk, '')
        .replaceFirst(_listNumber, '')
        .replaceFirst(_leadingJunk, '')
        .trim();
    return cutText(text, _maxLine);
  }

  /// Ingredientes de un renglón: ninguno si es un título, varios si los junta.
  static List<ImportedIngredient> parse(String line) {
    final original = tidy(line);
    if (original.isEmpty) return const [];
    final text = _normalize(original);

    final colon = text.indexOf(':');
    final beforeColon = colon < 0 ? null : text.substring(0, colon);
    if (beforeColon != null) {
      final rest = text.substring(colon + 1).trim();
      if (rest.isEmpty) return const [];
      if (_subtitle.hasMatch(plainText(beforeColon))) return parse(rest);
    } else if (_subtitle.hasMatch(plainText(text))) {
      return const [];
    }

    final pieces = text.split(_pieceSeparator);
    if (pieces.length > 1 && pieces.length <= 12 && pieces.every(_isBalanced)) {
      final parsed = [for (final p in pieces) _parseOne(p, original)];
      if (parsed.every((i) => i != null && i.hasAmount)) {
        return [for (final i in parsed) i!.ingredient(interpreted: true)];
      }
      if (parsed.every((i) => i != null && !i.hasAmount) &&
          _isPlainList(text, pieces)) {
        return [for (final i in parsed) i!.ingredient(interpreted: true)];
      }
    }
    final whole = _parseOne(text, original);
    // «Canela: al gusto».
    final one = beforeColon != null && whole != null && !whole.hasAmount
        ? _parseOne(beforeColon, original) ?? whole
        : whole;
    return one == null ? const [] : [one.ingredient()];
  }

  /// Una coma dentro de un paréntesis no separa ingredientes.
  static bool _isBalanced(String text) =>
      '('.allMatches(text).length == ')'.allMatches(text).length;

  /// «harina, azúcar y sal» o «sal y pimienta», pero no «canela, molida».
  static bool _isPlainList(String text, List<String> pieces) {
    if (!text.contains(RegExp(r'\s[ye]\s'))) return false;
    final maxWords = text.contains(',') ? 3 : 2;
    return pieces.every(
      (p) => p.replaceFirst(_nameTail, '').trim().split(' ').length <= maxWords,
    );
  }

  static String _normalize(String text) => text
      .replaceAll('⁄', '/')
      .replaceAll(RegExp('[–—−]'), '-')
      .replaceAllMapped(_fractionChars, (m) => ' ${_fractions[m[0]]} ')
      .replaceAll(RegExp(r'\.{2,}|…'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  static _Line? _parseOne(String text, String original) {
    final reader = _Reader(text);
    if (reader.tokens.isEmpty) return null;

    _Line? line(String name, [_Amount? amount]) {
      final clean = _cleanName(name);
      return clean.isEmpty ? null : _Line(clean, amount, original);
    }

    // «ralladura de 1 limón»: lo que se compra es el limón.
    final fruit = _partOfFruit.firstMatch(plainText(text))?.group(0);
    if (fruit != null) {
      final index = ' '.allMatches(fruit).length;
      final amount = index < reader.tokens.length ? reader.amount(index) : null;
      if (amount != null && amount.unit == 'u') {
        return line(reader.from(amount.next), amount.asInterpreted);
      }
    }

    final leading = reader.amount(0);
    if (leading != null) {
      final name = reader.from(leading.next);
      final extra = reader.extraAfter(leading);
      if (extra != null) {
        return line(
          reader.between(leading.next, extra.start),
          leading.plus(extra.amount),
        );
      }
      return line(name, leading);
    }
    final trailing = reader.trailing();
    if (trailing != null) {
      return line(reader.between(0, trailing.start), trailing.amount);
    }
    return line(text);
  }

  static String _cleanName(String raw) {
    var name = raw.replaceAll(_parenthesis, ' ');
    for (final cut in ['(', ',', ' -', ';']) {
      final index = name.indexOf(cut);
      if (index > 0) name = name.substring(0, index);
    }
    name = name
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll(RegExp(r'^[\s\-:.,;)=]+|[\s\-:.,;(=]+$'), '')
        .replaceFirst(_nameHead, '')
        // «leche (entera) y, si quiere, …» se cortó en la coma.
        .replaceFirst(RegExp(r'\s+[yeo]$'), '')
        .replaceFirst(_nameTail, '')
        .trim();
    // «+ 50 g para decorar» no nombra nada.
    if (_subtitle.hasMatch(plainText(name)) ||
        !name.contains(RegExp(r'\p{L}', unicode: true))) {
      return '';
    }
    name = cutText(name, _maxName).trim();
    return name[0].toUpperCase() + name.substring(1);
  }
}

class _Line {
  const _Line(this.name, this.amount, this.original);

  final String name;
  final _Amount? amount;
  final String original;

  bool get hasAmount => amount != null && !amount!.isVague;

  ImportedIngredient ingredient({bool interpreted = false}) {
    final quantity = amount?.quantity;
    final sane =
        quantity != null &&
        quantity.isFinite &&
        quantity > 0 &&
        quantity <= IngredientLineParser._maxQuantity;
    return ImportedIngredient(
      name: name,
      quantity: sane ? quantity : null,
      unit: amount?.unit,
      originalText: original,
      isInterpreted: interpreted || (amount?.interpreted ?? false),
    );
  }
}

/// Medida leída, ya en una unidad de la app.
class _Amount {
  const _Amount({
    required this.quantity,
    required this.next,
    this.unit,
    this.interpreted = false,
    this.isVague = false,
    this.isContainer = false,
    this.hasUnit = false,
  });

  final double? quantity;
  final String? unit;

  /// Primer trozo sin leer.
  final int next;
  final bool interpreted;

  /// «una pizca»: no dice cuánto.
  final bool isVague;

  /// Lata, sobre, vaso: la app no sabe cuánto trae.
  final bool isContainer;

  /// Traía la unidad escrita.
  final bool hasUnit;

  /// Cuántas unidades base vale, para sumar las de una misma medida.
  static const Map<String, (String, double)> _base = {
    'g': ('g', 1),
    'kg': ('g', 1000),
    'lb': ('g', 454),
    'oz': ('g', 28.35),
    'ml': ('ml', 1),
    'L': ('ml', 1000),
    'cda': ('cda', 1),
    'taza': ('cda', 16),
    'u': ('u', 1),
  };

  bool get isExact =>
      unit != null && const {'g', 'kg', 'lb', 'oz', 'ml', 'L'}.contains(unit);

  _Amount get asInterpreted => _copy(interpreted: true);

  _Amount _copy({
    double? quantity,
    String? unit,
    int? next,
    bool? interpreted,
  }) => _Amount(
    quantity: quantity ?? this.quantity,
    unit: unit ?? this.unit,
    next: next ?? this.next,
    interpreted: interpreted ?? this.interpreted,
    isVague: isVague,
    isContainer: isContainer,
    hasUnit: hasUnit,
  );

  /// Suma otra medida del mismo ingrediente; si no se puede, no dice nada.
  _Amount plus(_Amount other) {
    final mine = _base[unit];
    final theirs = _base[other.unit];
    final a = quantity;
    final b = other.quantity;
    if (mine == null ||
        theirs == null ||
        a == null ||
        b == null ||
        mine.$1 != theirs.$1) {
      return _Amount(quantity: null, next: other.next, interpreted: true);
    }
    return _copy(
      quantity: a + b * theirs.$2 / mine.$2,
      next: other.next,
      interpreted: true,
    );
  }
}

class _Token {
  _Token(this.text, this.start, this.end)
    : plain = plainText(text).replaceFirst(RegExp(r'\.+$'), '');

  final String text;
  final int start;
  final int end;
  final String plain;

  bool get isNumber {
    final c = text.codeUnitAt(0);
    return c >= 0x30 && c <= 0x39;
  }
}

/// Número leído; «1.000» son mil gramos pero un solo kilo.
class _Number {
  const _Number(this.value, this.next, {this.thousands, this.isRange = false});

  final double? value;
  final double? thousands;
  final int next;
  final bool isRange;
}

class _Reader {
  _Reader(this.source)
    : tokens = [
        for (final m in _pattern.allMatches(source))
          _Token(m[0]!, m.start, m.end),
      ];

  final String source;
  final List<_Token> tokens;

  static final RegExp _pattern = RegExp(
    r'[0-9]+(?:[.,][0-9]+)*|[/()+:,=~±;-]|[^\s0-9/()+:,=~±;-]+',
  );
  static final RegExp _thousands = RegExp(
    r'^[1-9][0-9]{0,2}(?:[.,][0-9]{3})+$',
  );

  static const Map<String, double> _words = {
    'un': 1,
    'una': 1,
    'uno': 1,
    'dos': 2,
    'tres': 3,
    'cuatro': 4,
    'cinco': 5,
    'seis': 6,
    'siete': 7,
    'ocho': 8,
    'nueve': 9,
    'diez': 10,
    'once': 11,
    'doce': 12,
  };
  static const Map<String, double> _parts = {
    'medio': 0.5,
    'media': 0.5,
    'cuarto': 0.25,
    'cuartos': 0.25,
    'tercio': 1 / 3,
    'tercios': 1 / 3,
  };
  static const Set<String> _about = {
    'unos',
    'unas',
    'aprox',
    'aproximadamente',
    'casi',
    '~',
    '±',
  };

  /// Unidad escrita → unidad de la app y por cuánto se multiplica.
  static final Map<String, (String, double)> _units = {
    for (final (unit, factor, words) in const [
      ('g', 1.0, 'g gr grs gramo gramos'),
      ('kg', 1.0, 'kg kgs kilo kilos kilogramo kilogramos'),
      ('lb', 1.0, 'lb lbs libra libras'),
      ('oz', 1.0, 'oz onza onzas'),
      ('ml', 1.0, 'ml mls cc mililitro mililitros'),
      ('ml', 10.0, 'cl centilitro centilitros'),
      ('ml', 100.0, 'dl decilitro decilitros'),
      ('L', 1.0, 'l lt lts litro litros'),
      ('taza', 1.0, 'taza tazas tz tza tzas'),
      ('cda', 1.0, 'cda cdas cucharada cucharadas cuchara cucharas'),
      (
        'cda',
        1 / 3,
        'cdta cdtas cdita cditas cucharadita cucharaditas cucharilla '
            'cucharillas',
      ),
      ('u', 1.0, 'u ud uds und unds unid unidad unidades pieza piezas'),
      ('u', 12.0, 'docena docenas'),
      ('u', 2.0, 'par pares'),
      ('botella', 1.0, 'botella botellas'),
      ('paquete', 1.0, 'paquete paquetes paq'),
    ])
      for (final word in words.split(' ')) word: (unit, factor),
  };
  static final Set<String> _containers =
      'lata latas latita sobre sobres sobrecito vaso vasos vasito barra barras '
              'barrita bolsa bolsas bolsita tarro tarros rama ramas ramita '
              'ramitas hoja hojas tableta tabletas frasco frascos caja cajas '
              'cajita carton cartones brick bricks tarrina tarrinas bote botes '
              'copa copas copita manojo pastilla pastillas cubo cubos cubito '
              'cubitos rebanada rebanadas rodaja rodajas trozo trozos pocillo '
              'pocillos medida medidas parte partes cucharon cucharones jarra '
              'pote potes lamina laminas pomo pomos'
          .split(' ')
          .toSet();
  static final Set<String> _vague =
      'pizca pizcas pizquita chorrito chorritos chorro chorreton punado '
              'punados punadito poco poquito pellizco toque gota gotas gotitas'
          .split(' ')
          .toSet();
  static final RegExp _modifier = RegExp(
    r'^(?:soper|colmad|ras|llen|generos|escas|grand|buen|bien)[aeos]*s?$',
  );

  String? _plain(int i) => i < tokens.length ? tokens[i].plain : null;

  String from(int i) =>
      i < tokens.length ? source.substring(tokens[i].start) : '';

  String between(int from, int to) => from >= to
      ? ''
      : source.substring(tokens[from].start, tokens[to - 1].end);

  _Number? _digits(int i) {
    if (i >= tokens.length || !tokens[i].isNumber) return null;
    final text = tokens[i].text;
    final isThousands = _thousands.hasMatch(text);
    final lastDot = text.lastIndexOf('.');
    final lastComma = text.lastIndexOf(',');
    final decimal = max(lastDot, lastComma);
    final value = decimal < 0
        ? double.tryParse(text)
        : double.tryParse(
            '${text.substring(0, decimal).replaceAll(RegExp('[.,]'), '')}'
            '.${text.substring(decimal + 1)}',
          );
    if (_plain(i + 1) == '/' && i + 2 < tokens.length) {
      final below = tokens[i + 2].isNumber
          ? double.tryParse(tokens[i + 2].text)
          : null;
      if (below != null && value != null) {
        // «200/250 g» no es una fracción sino «de 200 a 250».
        if (below > 16) return _Number(max(value, below), i + 3, isRange: true);
        return _Number(below == 0 ? null : value / below, i + 3);
      }
    }
    return _Number(
      value,
      i + 1,
      thousands: isThousands
          ? double.tryParse(text.replaceAll(RegExp('[.,]'), ''))
          : null,
    );
  }

  /// Un número sin rangos: «1 1/2», «1 y media», «tres cuartos».
  _Number? _single(int i) {
    final digits = _digits(i);
    if (digits != null) {
      final value = digits.value;
      if (value == null || value != value.truncateToDouble()) return digits;
      // «1 cuarto de kilo», «3 cuartos de litro».
      final times = _parts[_plain(digits.next)];
      if (times != null && times != 0.5 && _unit(digits.next + 1) != null) {
        return _Number(value * times, digits.next + 1);
      }
      final joined = _plain(digits.next) == 'y' ? digits.next + 1 : digits.next;
      final part = _fractionAt(joined, needsJoin: joined == digits.next);
      return part == null ? digits : _Number(value + part.$1, part.$2);
    }
    final word = _plain(i);
    if (word == null) return null;
    final part = _parts[word];
    if (part != null) {
      // «cuarto» solo es un número si detrás viene una unidad.
      if (part != 0.5 && _unit(i + 1) == null) return null;
      return _Number(part, i + 1);
    }
    final whole = _words[word];
    if (whole == null) return null;
    final next = _plain(i + 1);
    final times = _parts[next];
    if (times != null && times != 0.5) return _Number(whole * times, i + 2);
    if (next == 'y') {
      final extra = _parts[_plain(i + 2)];
      if (extra != null) return _Number(whole + extra, i + 3);
    }
    return _Number(whole, i + 1);
  }

  /// Fracción menor que 1 detrás de un entero.
  (double, int)? _fractionAt(int i, {required bool needsJoin}) {
    if (!needsJoin) {
      final part = _parts[_plain(i)];
      if (part != null) return (part, i + 1);
    }
    if (_plain(i + 1) != '/') return null;
    final number = _digits(i);
    final value = number?.value;
    if (value == null || value >= 1 || number!.isRange) return null;
    return (value, number.next);
  }

  _Number? _quantity(int start) {
    var i = start;
    var range = false;
    if (_plain(i) == 'entre') {
      range = true;
      i++;
    }
    while (_about.contains(_plain(i))) {
      i++;
    }
    if ((_plain(i) == 'alrededor' || _plain(i) == 'cerca') &&
        _plain(i + 1) == 'de') {
      i += 2;
    }
    final first = _single(i);
    if (first == null) return null;
    final joiner = _plain(first.next);
    if (joiner == '-' ||
        joiner == 'a' ||
        joiner == 'o' ||
        (range && joiner == 'y')) {
      final second = _single(first.next + 1);
      if (second != null &&
          // «2 tazas o 1 vaso» no llega aquí; «1 o 2 tazas», sí.
          first.value != null &&
          second.value != null) {
        final top = first.value! > second.value! ? first : second;
        return _Number(
          top.value,
          second.next,
          thousands: top.thousands,
          isRange: true,
        );
      }
    }
    return first;
  }

  ({String? unit, double factor, int next, bool vague, bool container})? _unit(
    int start,
  ) {
    var i = start;
    if (_plain(i) == 'de') i++;
    final word = _plain(i);
    if (word == null) return null;
    var next = i + 1;
    if (_vague.contains(word)) {
      return (unit: null, factor: 1, next: next, vague: true, container: false);
    }
    final known = _units[word];
    final container = _containers.contains(word);
    if (known == null && !container) return null;
    var factor = known?.$2 ?? 1.0;
    final isSpoon = known?.$1 == 'cda';
    if (isSpoon || container || known?.$1 == 'taza') {
      while (_plain(next) != null && _modifier.hasMatch(_plain(next)!)) {
        next++;
      }
    }
    if (isSpoon && factor == 1) {
      final of = _plain(next) == 'de' ? next + 1 : next;
      final kind = _plain(of);
      if (kind == 'postre') {
        factor = 2 / 3;
        next = of + 1;
      } else if (kind == 'pequena' || kind == 'pequenas') {
        factor = 1 / 3;
        next = of + 1;
      } else if ((kind == 'te' || kind == 'cafe') &&
          of > next &&
          _plain(of + 1) == 'de') {
        factor = 1 / 3;
        next = of + 1;
      }
    } else if ((isSpoon || known?.$1 == 'taza') &&
        _plain(next) == 'de' &&
        (_plain(next + 1) == 'te' || _plain(next + 1) == 'cafe') &&
        _plain(next + 2) == 'de') {
      // «cucharadita de café de canela»: el café es el tamaño.
      next += 2;
    }
    return (
      unit: known?.$1,
      factor: factor,
      next: next,
      vague: false,
      container: container,
    );
  }

  /// Número con su unidad, sin mirar qué viene después.
  _Amount? _basic(int i) {
    final number = _quantity(i);
    // «unas gotas»: aproxima sin dar un número.
    final about = _about.contains(_plain(i)) ? i + 1 : i;
    final unit = _unit(number?.next ?? about);
    if (number == null) {
      // «taza y media de harina», «gotas de vainilla».
      if (unit == null) return null;
      if (unit.vague) {
        return _Amount(quantity: null, next: unit.next, isVague: true);
      }
      final extra = _plain(unit.next) == 'y'
          ? _parts[_plain(unit.next + 1)]
          : null;
      if (extra == null || unit.unit == null) return null;
      return _Amount(
        quantity: (1 + extra) * unit.factor,
        unit: unit.unit,
        next: unit.next + 2,
        hasUnit: true,
        interpreted: unit.factor != 1,
      );
    }
    if (unit == null) {
      final value = number.thousands ?? number.value;
      return _Amount(
        quantity: value,
        // En «3 de azúcar» la unidad se quedó sin decir.
        unit:
            (value != null && value > IngredientLineParser._maxPieces) ||
                _plain(number.next) == 'de'
            ? null
            : 'u',
        next: number.next,
        interpreted: number.isRange,
      );
    }
    if (unit.vague) {
      return _Amount(quantity: null, next: unit.next, isVague: true);
    }
    final small = unit.unit == 'g' || unit.unit == 'ml' || unit.unit == 'u';
    var value = small ? number.thousands ?? number.value : number.value;
    var next = unit.next;
    if (_plain(next) == 'y') {
      final extra = _fractionAt(next + 1, needsJoin: false);
      if (extra != null && _unit(extra.$2) == null) {
        value = value == null ? null : value + extra.$1;
        next = extra.$2;
      }
    }
    return _Amount(
      quantity: value == null ? null : value * unit.factor,
      unit: unit.unit,
      next: next,
      hasUnit: true,
      isContainer: unit.container,
      interpreted: number.isRange || unit.factor != 1,
    );
  }

  /// Medida que empieza en [i], con la equivalencia o la suma que la siga.
  _Amount? amount(int i) {
    var result = _basic(i);
    if (result == null || result.isVague) return result;

    if (result.isContainer && _plain(result.next) == 'de') {
      final each = _basic(result.next + 1);
      if (each != null && each.isExact) {
        return each._copy(
          quantity: (each.quantity ?? 0) * (result.quantity ?? 0),
          interpreted: true,
        );
      }
    }
    // Lo que sigue pegado: otra forma de decir lo mismo, o algo más.
    for (var turns = 0; turns < 4; turns++) {
      final joiner = _plain(result!.next);
      if (joiner == null) break;
      final other = _basic(result.next + 1);
      if (other == null || !other.hasUnit) break;
      if (joiner == '(' && _plain(other.next) == ')') {
        result = _prefer(result, other)._copy(next: other.next + 1);
      } else if (joiner == '-' || joiner == 'a') {
        final bigger = (other.quantity ?? 0) > (result.quantity ?? 0);
        result = (other.unit == result.unit && bigger ? other : result)._copy(
          next: other.next,
          interpreted: true,
        );
      } else if (joiner == 'o' || joiner == '/' || joiner == '=') {
        result = _prefer(result, other)._copy(next: other.next);
      } else if (joiner == '+' || joiner == 'y' || joiner == 'mas') {
        result = result.plus(other);
      } else {
        break;
      }
    }
    return _withLaterExact(result!);
  }

  /// «1 lata de leche condensada (397 g)», «1 cucharadita de sal, 5 g».
  _Amount _withLaterExact(_Amount amount) {
    if (amount.isExact || amount.unit == 'u') return amount;
    for (var i = amount.next; i < tokens.length; i++) {
      if (tokens[i].text == ',') {
        final after = _basic(i + 1);
        if (after != null && after.isExact && _closes(after.next)) {
          return _prefer(amount, after)._copy(next: amount.next);
        }
      }
      if (tokens[i].text != '(') continue;
      final inside = _basic(i + 1);
      if (inside == null || _plain(inside.next) != ')') return amount;
      return _prefer(amount, inside)._copy(next: amount.next);
    }
    return amount;
  }

  /// Entre dos formas de decir lo mismo gana el peso o el volumen exacto.
  static _Amount _prefer(_Amount a, _Amount b) {
    if (a.isExact || a.unit == 'u' || !b.isExact) return a;
    // «2 latas (397 g)»: no se sabe si es cada una o las dos.
    final ambiguous =
        (a.isContainer || a.unit == 'botella' || a.unit == 'paquete') &&
        a.quantity != 1;
    return ambiguous ? a : b.asInterpreted;
  }

  /// «100 g de azúcar + 50 g para decorar».
  ({int start, _Amount amount})? extraAfter(_Amount first) {
    var depth = 0;
    for (var i = first.next; i < tokens.length; i++) {
      final joiner = tokens[i].plain;
      // «8 huevos (4+4)» explica los mismos 8.
      if (joiner == '(') depth++;
      if (joiner == ')') depth--;
      if (depth > 0) continue;
      if (joiner != '+' && joiner != 'mas' && joiner != 'y') continue;
      final other = _basic(i + 1);
      if (other != null && (other.hasUnit || joiner == '+')) {
        return (start: i, amount: other);
      }
    }
    return null;
  }

  /// Ahí termina la medida: no hay más, o sigue una aclaración.
  bool _closes(int i) => const {null, '', ',', '(', ')'}.contains(_plain(i));

  /// Medida detrás del nombre: «harina: 250 g», «huevos x 3».
  ({int start, _Amount amount})? trailing() {
    for (var i = 1; i < tokens.length; i++) {
      final found = _basic(i);
      if (found == null) continue;
      if (found.isVague) {
        if (_plain(found.next) == null) return (start: i, amount: found);
        continue;
      }
      final previous = tokens[i - 1].plain;
      final separated = const {':', '-', 'x', '(', '='}.contains(previous);
      final whole = amount(i)!;
      final after = _plain(whole.next);
      final closes =
          _closes(whole.next) ||
          // «20 g o media cucharadita de la seca»: vale la primera.
          (_plain(found.next) == 'o' && whole.next > found.next);
      final accepted = found.hasUnit
          ? closes || previous == ':'
          : (separated && (closes || previous == ':')) ||
                (after == null &&
                    tokens[i].isNumber &&
                    (found.quantity ?? 0) > 0 &&
                    found.quantity! <= 24 &&
                    previous != 'tipo' &&
                    previous != 'de');
      if (!accepted) continue;
      var start = i;
      while (start > 1 &&
          const {':', '-', 'x', '(', '='}.contains(tokens[start - 1].plain)) {
        start--;
      }
      return (start: start, amount: whole);
    }
    return null;
  }
}
