/// Primeros [max] caracteres sin partir un emoji: medio emoji no se puede pintar.
String cutText(String text, int max) {
  if (text.length <= max) return text;
  final splits = (text.codeUnitAt(max - 1) & 0xfc00) == 0xd800;
  return text.substring(0, splits ? max - 1 : max);
}

/// Texto libre de cómo se hace una receta, con sus renglones.
abstract final class PreparationNotes {
  static const int maxLength = 8000;

  static final RegExp _invisible = RegExp(
    '[\u0000-\u0008\u000b-\u001f\u007f\u200b-\u200f\u2028-\u202e\ufeff]',
  );

  /// Texto limpio y recortado a [maxLength], o `null` si no queda nada.
  static String? clean(String? raw) {
    if (raw == null) return null;
    final lines = raw
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n')
        .replaceAll(_invisible, '')
        .split('\n')
        .map((line) => line.replaceAll(RegExp(r'\s+'), ' ').trim());
    final text = lines.join('\n').replaceAll(RegExp(r'\n{3,}'), '\n\n').trim();
    if (text.isEmpty) return null;
    return cutText(text, maxLength).trim();
  }
}
