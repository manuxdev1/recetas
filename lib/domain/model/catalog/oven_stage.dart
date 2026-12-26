import 'package:recetas/domain/model/catalog/recipe_version.dart';
import 'package:recetas/domain/model/catalog/supply_matcher.dart';

/// Saca del texto de la preparación la etapa de horno, solo si está claro.
abstract final class OvenStage {
  static const int _maxMinutes = 600;
  static const int _maxSentence = 1000;

  static final RegExp _bake = RegExp(
    r'\bhorne(?!ad)\w*|\b(?:al|en(?: el| un)?|dentro del) horno\b',
  );

  /// Desde aquí el tiempo ya no es de horno.
  static final RegExp _after = RegExp(
    r'\b(?:repos|enfri|saca|saque|retir|apag)',
  );
  static const String _duration =
      r"(?:(\d{1,3})(?:\s*(?:-|–|a|o)\s*\d{1,3})?\s*(?:minutos?|mins?|')(?![a-z])"
      r'|(\d|una?|media)\s*(?:horas?|h)\b'
      r'(?:\s*(?:y|con)\s*(media|cuarto|\d{1,2}))?)';
  static final RegExp _time = RegExp(_duration);
  static final RegExp _timeThenOven = RegExp(
    '$_duration'
    r'\s+(?:en el|de|al)\s+horn',
  );
  static final RegExp _temperature = RegExp(
    r'(?:(\d{2,3})\s*(?:-|–|a|o)\s*)?(\d{2,3})\s*'
    r'(?:[°º˚]\s*([cf])?|grados(?:\s*(c|f)\w*)?)(?![a-z])',
  );

  /// [cookMinutes] es el tiempo de cocción que diga la página; vale solo si la
  /// preparación habla del horno.
  static RecipeStage? find(String notes, {int? cookMinutes}) {
    final minutes = <int>{};
    final temperatures = <String>{};
    String? bakingTemperature;
    var usesOven = false;

    final sentences = plainText(
      notes.replaceAll('\n', '. '),
    ).replaceAll('min.', 'min ').split(RegExp(r'[;!]|\.(?=\s|$)'));
    for (final sentence in sentences) {
      if (sentence.length > _maxSentence || !sentence.contains('horn')) {
        continue;
      }
      usesOven = true;
      final heat = _temperature.firstMatch(sentence);
      final note = heat == null ? null : _note(heat);
      if (note != null) temperatures.add(note);

      final found = <int>{};
      final start = _bake.firstMatch(sentence)?.start;
      if (start != null) {
        final rest = sentence.substring(start);
        final end = _after.firstMatch(rest)?.start ?? rest.length;
        for (final m in _time.allMatches(rest.substring(0, end))) {
          found.add(_minutes(m));
        }
      }
      if (found.isEmpty && !_after.hasMatch(sentence)) {
        final before = _timeThenOven.firstMatch(sentence);
        if (before != null) found.add(_minutes(before));
      }
      if (found.isNotEmpty && note != null) bakingTemperature = note;
      minutes.addAll(found);
    }
    if (!usesOven) return null;
    if (minutes.isEmpty && cookMinutes != null) minutes.add(cookMinutes);
    // Dos tiempos son dos horneadas distintas: mejor preguntar.
    if (minutes.length != 1) return null;
    final total = minutes.single;
    if (total < 1 || total > _maxMinutes) return null;
    return RecipeStage(
      index: 1,
      name: 'Hornear',
      temperatureNote:
          bakingTemperature ??
          (temperatures.length == 1 ? temperatures.single : ''),
      minutes: total,
    );
  }

  static int _minutes(RegExpMatch match) {
    final plain = match[1];
    if (plain != null) return int.parse(plain);
    final hours = switch (match[2]) {
      'media' => 30,
      'un' || 'una' => 60,
      final digits => int.parse(digits!) * 60,
    };
    return hours +
        switch (match[3]) {
          null => 0,
          'media' => 30,
          'cuarto' => 15,
          final digits => int.parse(digits),
        };
  }

  static String _note(RegExpMatch match) {
    final from = match[1];
    final to = match[2]!;
    final letter = match[3] ?? match[4];
    final fahrenheit = letter == null ? int.parse(to) >= 300 : letter == 'f';
    return '${from == null ? '' : '$from-'}$to °${fahrenheit ? 'F' : 'C'}';
  }
}
