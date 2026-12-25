/// Trozo de texto a la vista de una página.
class HtmlBlock {
  const HtmlBlock(this.text, {this.level = 0, this.isItem = false});

  final String text;

  /// 1 a 6 si es un título.
  final int level;
  final bool isItem;
}

/// Propiedad de microdatos (`itemprop`).
typedef HtmlProp = ({String name, String value});

/// Recorre una página una sola vez y saca lo que puede llevar una receta. No
/// arma el árbol: una etiqueta sin cerrar o mal puesta no lo detiene, y una
/// página enorme cuesta lo que mide.
class HtmlScanner {
  HtmlScanner(this._html) {
    _scan();
    _flush();
  }

  final String _html;

  final List<HtmlBlock> blocks = [];
  final List<HtmlProp> props = [];
  final List<String> jsonLd = [];
  String title = '';

  static const int _maxBlocks = 20000;
  static const int _maxOpenProps = 12;
  static const int _maxProps = 2000;
  static const int _maxPropText = 20000;

  static const Set<String> _wantedProps = {
    'recipeingredient',
    'ingredients',
    'recipeinstructions',
    'recipeyield',
    'cooktime',
  };

  /// Su contenido no es texto de la página.
  static const Set<String> _raw = {
    'script',
    'style',
    'title',
    'textarea',
    'noscript',
    'template',
    'iframe',
    'svg',
  };
  static const Set<String> _skipped = {
    'nav',
    'footer',
    'button',
    'select',
    'figcaption',
  };
  static const Set<String> _breaks = {
    'address',
    'article',
    'aside',
    'blockquote',
    'body',
    'br',
    'dd',
    'details',
    'div',
    'dl',
    'dt',
    'fieldset',
    'figure',
    'form',
    'h1',
    'h2',
    'h3',
    'h4',
    'h5',
    'h6',
    'header',
    'hr',
    'li',
    'main',
    'ol',
    'p',
    'section',
    'summary',
    'table',
    'tbody',
    'tr',
    'ul',
  };
  static const Set<String> _void = {'meta', 'link', 'img', 'br', 'hr', 'input'};

  static final Map<String, RegExp> _rawEnd = {
    for (final tag in _raw) tag: RegExp('</$tag', caseSensitive: false),
  };
  static final RegExp _attribute = RegExp(
    r'''([a-zA-Z][a-zA-Z0-9:-]{0,40})\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s"'>]+))''',
  );

  final StringBuffer _text = StringBuffer();
  final List<_OpenProp> _open = [];
  int _level = 0;
  bool _inItem = false;
  String? _skipping;
  int _skipDepth = 0;

  void _scan() {
    var i = 0;
    while (i < _html.length && blocks.length < _maxBlocks) {
      final tag = _html.indexOf('<', i);
      if (tag < 0) {
        _addText(_html.substring(i));
        return;
      }
      if (tag > i) _addText(_html.substring(i, tag));
      if (_html.startsWith('<!--', tag)) {
        final end = _html.indexOf('-->', tag + 4);
        if (end < 0) return;
        i = end + 3;
        continue;
      }
      final closing = _html.startsWith('/', tag + 1);
      final nameStart = tag + (closing ? 2 : 1);
      if (!_isLetter(nameStart)) {
        // «<!DOCTYPE>» se salta; un «<» suelto es texto.
        if (_html.startsWith('!', nameStart) ||
            _html.startsWith('?', nameStart)) {
          final end = _html.indexOf('>', nameStart);
          if (end < 0) return;
          i = end + 1;
        } else {
          _addText('<');
          i = tag + 1;
        }
        continue;
      }
      var nameEnd = nameStart;
      while (nameEnd < _html.length && !_endsName(nameEnd)) {
        nameEnd++;
      }
      final end = _tagEnd(nameEnd);
      if (end < 0) return;
      final name = _html.substring(nameStart, nameEnd).toLowerCase();
      i = end + 1;
      if (closing) {
        _onClose(name);
      } else if (_raw.contains(name)) {
        final close = _html.indexOf(_rawEnd[name]!, i);
        if (close < 0) return;
        _onRaw(name, _html.substring(nameEnd, end), _html.substring(i, close));
        final closeEnd = _html.indexOf('>', close);
        if (closeEnd < 0) return;
        i = closeEnd + 1;
      } else {
        _onOpen(name, _html.substring(nameEnd, end));
      }
    }
  }

  bool _isLetter(int i) {
    if (i >= _html.length) return false;
    final c = _html.codeUnitAt(i) | 0x20;
    return c >= 0x61 && c <= 0x7a;
  }

  bool _endsName(int i) {
    final c = _html.codeUnitAt(i);
    return c <= 0x20 || c == 0x3e || c == 0x2f;
  }

  /// El `>` que cierra la etiqueta, sin contar los que van entre comillas.
  int _tagEnd(int start) {
    var afterEquals = false;
    for (var i = start; i < _html.length; i++) {
      final c = _html.codeUnitAt(i);
      if (c == 0x3e) return i;
      if (afterEquals && (c == 0x22 || c == 0x27)) {
        i = _html.indexOf(String.fromCharCode(c), i + 1);
        if (i < 0) return -1;
      }
      if (c > 0x20) afterEquals = c == 0x3d;
    }
    return -1;
  }

  static Map<String, String> _attributes(String raw) => {
    for (final m in _attribute.allMatches(raw))
      m[1]!.toLowerCase(): m[2] ?? m[3] ?? m[4] ?? '',
  };

  void _onRaw(String name, String attributes, String content) {
    if (name == 'title' && title.isEmpty) {
      title = decode(content).replaceAll(RegExp(r'\s+'), ' ').trim();
    } else if (name == 'script' &&
        (_attributes(attributes)['type'] ?? '').toLowerCase().contains(
          'ld+json',
        )) {
      jsonLd.add(content);
    }
  }

  void _onOpen(String name, String attributes) {
    if (_skipping != null) {
      if (name == _skipping) _skipDepth++;
      return;
    }
    if (_skipped.contains(name)) {
      _flush();
      _skipping = name;
      _skipDepth = 1;
      return;
    }
    for (final prop in _open) {
      if (prop.tag == name) prop.depth++;
    }
    _break(name, opening: true);
    if (name.length == 2 && name.startsWith('h') && name != 'hr') {
      _level = int.tryParse(name[1]) ?? 0;
    }
    if (attributes.contains('itemprop')) _openProp(name, attributes);
  }

  void _openProp(String tag, String attributes) {
    final values = _attributes(attributes);
    final names = (values['itemprop'] ?? '').toLowerCase().split(' ');
    final name = names.where(_wantedProps.contains).firstOrNull;
    if (name == null || props.length >= _maxProps) return;
    final value = values['content'] ?? values['datetime'];
    if (value != null) {
      props.add((name: name, value: decode(value)));
    } else if (!_void.contains(tag) && _open.length < _maxOpenProps) {
      _open.add(_OpenProp(name, tag));
    }
  }

  void _onClose(String name) {
    if (_skipping != null) {
      if (name == _skipping && --_skipDepth == 0) _skipping = null;
      return;
    }
    _break(name, opening: false);
    for (final prop in _open) {
      if (prop.tag == name) prop.depth--;
    }
    _open.removeWhere((prop) {
      if (prop.depth > 0) return false;
      final lines = decode('${prop.text}').split('\n').map((l) => l.trim());
      props.add((
        name: prop.name,
        value: lines.where((l) => l.isNotEmpty).join('\n'),
      ));
      return true;
    });
  }

  /// Fin de renglón. Dentro de un punto de lista los párrafos no lo parten.
  void _break(String name, {required bool opening}) {
    if (name == 'td' || name == 'th') _addText(' ');
    if (!_breaks.contains(name)) return;
    for (final prop in _open) {
      prop.add('\n');
    }
    final isList = name == 'li' || name == 'ul' || name == 'ol';
    final isHeading = name.length == 2 && name.startsWith('h') && name != 'hr';
    if (_inItem && !isList && !isHeading) {
      _text.write(' ');
      return;
    }
    _flush();
    if (isList || isHeading) _inItem = opening && name == 'li';
    if (isHeading && !opening) _level = 0;
  }

  void _addText(String raw) {
    if (_skipping != null) return;
    _text.write(raw);
    for (final prop in _open) {
      prop.add(raw);
    }
  }

  void _flush() {
    if (_text.isEmpty) return;
    final text = decode(
      _text.toString(),
    ).replaceAll(RegExp(r'\s+'), ' ').trim();
    _text.clear();
    if (text.isEmpty) return;
    blocks.add(HtmlBlock(text, level: _level, isItem: _inItem));
  }

  static final RegExp _entity = RegExp(
    r'&(#[0-9]{1,7}|#[xX][0-9a-fA-F]{1,6}|[a-zA-Z][a-zA-Z0-9]{1,9});',
  );

  static final Map<String, String> _entities = {
    for (final pair
        in 'amp=& lt=< gt=> quot=" apos=\' aacute=á eacute=é iacute=í '
                'oacute=ó uacute=ú Aacute=Á Eacute=É Iacute=Í Oacute=Ó '
                'Uacute=Ú ntilde=ñ Ntilde=Ñ uuml=ü Uuml=Ü agrave=à egrave=è '
                'ograve=ò ccedil=ç Ccedil=Ç deg=° ordm=º ordf=ª frac12=½ '
                'frac14=¼ frac34=¾ frac13=⅓ frac23=⅔ frac18=⅛ frasl=⁄ '
                'ndash=– mdash=— hellip=… lsquo=‘ rsquo=’ ldquo=“ rdquo=” '
                'laquo=« raquo=» iexcl=¡ iquest=¿ times=× bull=• middot=· '
                'euro=€'
            .split(' '))
      pair.substring(0, pair.indexOf('=')): pair.substring(
        pair.indexOf('=') + 1,
      ),
    'nbsp': ' ',
    'ensp': ' ',
    'emsp': ' ',
    'thinsp': ' ',
    'shy': '',
  };

  /// Cambia las entidades («&ntilde;», «&#189;») por su letra.
  static String decode(String text) => !text.contains('&')
      ? text
      : text.replaceAllMapped(_entity, (m) {
          final body = m[1]!;
          if (!body.startsWith('#')) return _entities[body] ?? m[0]!;
          final isHex = body[1] == 'x' || body[1] == 'X';
          final code = isHex
              ? int.parse(body.substring(2), radix: 16)
              : int.parse(body.substring(1));
          final isText =
              code >= 0x20 &&
              code <= 0x10ffff &&
              !(code >= 0xd800 && code <= 0xdfff);
          return isText ? String.fromCharCode(code) : ' ';
        });
}

class _OpenProp {
  _OpenProp(this.name, this.tag);

  final String name;
  final String tag;
  final StringBuffer text = StringBuffer();
  int depth = 1;

  void add(String value) {
    if (text.length < HtmlScanner._maxPropText) text.write(value);
  }
}
