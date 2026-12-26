import 'package:recetas/domain/model/catalog/supply.dart';

const Map<String, String> _plainLetters = {
  'á': 'a',
  'à': 'a',
  'ä': 'a',
  'â': 'a',
  'ã': 'a',
  'é': 'e',
  'è': 'e',
  'ë': 'e',
  'ê': 'e',
  'í': 'i',
  'ì': 'i',
  'ï': 'i',
  'î': 'i',
  'ó': 'o',
  'ò': 'o',
  'ö': 'o',
  'ô': 'o',
  'õ': 'o',
  'ú': 'u',
  'ù': 'u',
  'ü': 'u',
  'û': 'u',
  'ñ': 'n',
  'ç': 'c',
};

/// Minúsculas, sin acentos y con un solo espacio entre palabras.
String plainText(String text) => text
    .toLowerCase()
    .split('')
    .map((c) => _plainLetters[c] ?? c)
    .join()
    // Acentos sueltos de textos con letras descompuestas.
    .replaceAll(RegExp('[\u0300-\u036f]'), '')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

/// Resultado de buscar un ingrediente entre los insumos: [supply] si es claro;
/// si no, [candidates] que se le preguntan al usuario.
class SupplyMatch {
  const SupplyMatch({this.supply, this.candidates = const []});

  final Supply? supply;
  final List<Supply> candidates;
}

/// Empareja nombres de ingredientes con insumos propios sin adivinar: solo
/// decide si el nombre es el mismo o le sobran palabras que no cambian nada.
abstract final class SupplyMatcher {
  static const int _maxCandidates = 3;

  static const Set<String> _connectors = {
    'de',
    'del',
    'la',
    'el',
    'los',
    'las',
    'en',
    'y',
    'o',
    'a',
    'al',
    'para',
    'con',
    'un',
    'una',
    'gusto',
  };

  /// Detalles que no cambian de qué insumo se trata, sea cual sea.
  static final Set<String> _fillers = _stems(
    'grande mediano mediana pequeno pequena chico chica fresco fresca comun '
    'corriente normal tamizada tamizado batido batida derretida derretido '
    'picado picada molido molida',
  );

  /// Detalles que solo sobran con ese insumo: «azúcar blanca» es azúcar, pero
  /// «chocolate blanco» no es cualquier chocolate.
  static final Map<String, Set<String>> _fillersByHead = {
    'harina': _stems('trigo blanca todo uso'),
    'azucar': _stems('blanca refinada refino granulada'),
    'aceite': _stems('vegetal'),
    'leche': _stems('entera vaca fluida liquida'),
    'sal': _stems('fina mesa'),
    'huevo': _stems('gallina'),
    'agua': _stems('tibia templada fria caliente hirviendo potable'),
    'arroz': _stems('blanco'),
    'vinagre': _stems('blanco'),
  }.map((head, words) => MapEntry(_stem(head), words));

  /// Compartir solo esta palabra no hace parecidos a dos insumos.
  static const Set<String> _weak = {'polvo'};

  static SupplyMatch match(String name, List<Supply> supplies) {
    final wanted = _tokens(name);
    if (wanted.isEmpty) return const SupplyMatch();
    final tokens = {for (final s in supplies) s: _tokens(s.name)};

    List<Supply> where(bool Function(Set<String> other) test) => [
      for (final entry in tokens.entries)
        if (test(entry.value)) entry.key,
    ];

    final essential = _essential(wanted);
    for (final equal in [
      where((other) => _same(other, wanted)),
      where((other) => _same(_essential(other), essential)),
    ]) {
      if (equal.length == 1) return SupplyMatch(supply: equal.single);
      if (equal.isNotEmpty) return SupplyMatch(candidates: equal);
    }

    double likeness(Supply supply) {
      final other = _essential(tokens[supply]!);
      final common = other.intersection(essential);
      if (common.difference(_weak).isEmpty) return 0;
      return common.length / other.union(essential).length;
    }

    final similar = supplies.where((s) => likeness(s) > 0).toList()
      ..sort((a, b) => likeness(b).compareTo(likeness(a)));
    return SupplyMatch(candidates: similar.take(_maxCandidates).toList());
  }

  /// Mismo insumo escrito de otra forma (mayúsculas, acentos o plural).
  static bool isSameName(String a, String b) {
    final tokens = _tokens(a);
    return tokens.isNotEmpty && _same(tokens, _tokens(b));
  }

  static bool _same(Set<String> a, Set<String> b) =>
      a.length == b.length && a.containsAll(b);

  /// Quita lo que sobra; si todo sobra, deja el nombre como está.
  static Set<String> _essential(Set<String> tokens) {
    if (tokens.isEmpty) return tokens;
    final rest = tokens
        .difference(_fillers)
        .difference(_fillersByHead[tokens.first] ?? const {});
    return rest.isEmpty ? tokens : rest;
  }

  static Set<String> _tokens(String name) => _stems(
    plainText(name)
        .replaceAll(RegExp(r'\([^)]*\)'), ' ')
        .replaceAll(RegExp('[^a-z0-9]+'), ' ')
        // «sin sal» es una sola característica; no debe parecerse a la sal.
        .replaceAll(RegExp(r'\bsin '), 'sin'),
  );

  static Set<String> _stems(String words) => {
    for (final word in words.split(' '))
      if (word.isNotEmpty && !_connectors.contains(word)) _stem(word),
  };

  /// Raíz común de singular y plural (limón/limones, nuez/nueces, leche/leches).
  /// No es una palabra real: solo sirve para comparar.
  static String _stem(String word) {
    if (word.length <= 3) return word;
    var stem = word;
    for (final ending in ['s', 'e']) {
      if (stem.length > 3 && stem.endsWith(ending)) {
        stem = stem.substring(0, stem.length - 1);
      }
    }
    return stem.endsWith('z') ? '${stem.substring(0, stem.length - 1)}c' : stem;
  }
}
