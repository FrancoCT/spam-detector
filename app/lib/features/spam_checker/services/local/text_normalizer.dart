/// Port en Dart de `backend/text_normalizer.py` para inferencia offline.
///
/// Reproduce paso a paso `normalizar_texto()`: desescapado HTML, limpieza de
/// caracteres invisibles, normalización Unicode NFKC y sustitución de URLs,
/// correos, teléfonos, montos y números largos por tokens estándar.
library;

import 'python_compat.dart';

/// Normalizador de texto equivalente a `normalizar_texto()` del backend.
class TextNormalizer {
  TextNormalizer({
    required Map<String, String> html5Entities,
    required Map<int, String> invalidCharrefs,
    required Set<int> invalidCodepoints,
    required Map<int, String> nfkcMap,
    required Map<int, int> compositionMap,
  })  : _html5 = html5Entities,
        _invalidCharrefs = invalidCharrefs,
        _invalidCodepoints = invalidCodepoints,
        _nfkc = nfkcMap,
        _composition = compositionMap;

  /// Construye el normalizador a partir de la sección `texto` del JSON exportado.
  factory TextNormalizer.fromJson(Map<String, dynamic> json) {
    final html5 = (json['html5'] as Map<String, dynamic>).map(
      (String key, dynamic value) => MapEntry(key, value as String),
    );
    final charrefs = (json['charrefs_invalidos'] as Map<String, dynamic>).map(
      (String key, dynamic value) => MapEntry(int.parse(key), value as String),
    );
    final codepoints = (json['codepoints_invalidos'] as List<dynamic>)
        .map((dynamic value) => (value as num).toInt())
        .toSet();
    final nfkc = (json['nfkc'] as Map<String, dynamic>).map(
      (String key, dynamic value) => MapEntry(int.parse(key), value as String),
    );
    final composition = <int, int>{};
    (json['composicion'] as Map<String, dynamic>).forEach((String key, dynamic value) {
      final parts = key.split(',');
      composition[_pairKey(int.parse(parts[0]), int.parse(parts[1]))] =
          (value as num).toInt();
    });

    return TextNormalizer(
      html5Entities: html5,
      invalidCharrefs: charrefs,
      invalidCodepoints: codepoints,
      nfkcMap: nfkc,
      compositionMap: composition,
    );
  }

  final Map<String, String> _html5;
  final Map<int, String> _invalidCharrefs;
  final Set<int> _invalidCodepoints;
  final Map<int, String> _nfkc;
  final Map<int, int> _composition;

  static final RegExp _charref = pyRegex(
    r'&(#[0-9]+;?|#[xX][0-9a-fA-F]+;?|[^\t\n\f <&#;]{1,32};?)',
  );

  static final RegExp _invisibleChars = pyRegex(
    r'[\u00ad\u034f\u061c\u115f\u1160\u17b4\u17b5\u180e'
    r'\u200b-\u200f\u202a-\u202e\u2060-\u206f\ufeff'
    r'\u{1d173}-\u{1d17a}]',
  );

  static final RegExp _excelCr = pyRegex(r'_x000[dDaA]_');

  static final RegExp _htmlTag = pyRegex(
    r'<(?!(?:URL|EMAIL|TEL|RFC|DINERO|NOMBRE|NUM)' '$pyB' r')[^>]{1,120}>',
  );

  static final RegExp _emailDefanged = pyRegex(
    '$pyB' r'[\p{L}\p{N}_.+\-]+(?:' '$pyS' r'*\[at\]' '$pyS' r'*|@)'
    r'[\p{L}\p{N}_\-]+(?:\[\.\]|\.)[\p{L}\p{N}_.\[\]\-]+' '$pyB',
    ignoreCase: true,
  );

  static final RegExp _emailTag = pyRegex(
    '<$pyS*EMAIL$pyS*>',
    ignoreCase: true,
  );

  static final RegExp _urlScheme = pyRegex(
    r'(?:hxxps?|https?|ftp)://' '$pyNotS' r'+|www(?:\[\.\]|\.)' '$pyNotS+',
    ignoreCase: true,
  );

  static final RegExp _domainDefanged = pyRegex(
    '$pyB' r'[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?(?:\[\.\][a-z0-9-]{2,})+(?:/'
    '$pyNotS*)?',
    ignoreCase: true,
  );

  static final RegExp _domainPlain = pyRegex(
    '$pyB' r'[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?\.'
    r'(?:com|net|org|mx|es|ru|cn|uk|de|br|fr|it|in|au|ca|info|biz|xyz|top|tk|ml|ga|cf|gq|'
    r'site|online|shop|click|ly|gy|gl|co|io|me|tv|us|pe|ar|cl|ve|do|pl|cz|nl|at|ch|be|se|'
    r'jp|vn|id|my|sg|hk|tw|za|ke|ng|tz|eg|ma|ir|pk|bd|ua|by|ro|hu|tr|eu|gov|edu|gob)'
    r'(?:\.[a-z]{2})?(?:/' '$pyNotS*)?$pyB',
    ignoreCase: true,
  );

  static final RegExp _telTag = pyRegex(
    '<$pyS*TELEFONO$pyS*>$pyD*',
    ignoreCase: true,
  );

  static final RegExp _rfcTag = pyRegex('<$pyS*RFC$pyS*>', ignoreCase: true);

  static final RegExp _money = pyRegex(
    r'(?:(?:\$|€|£|US\$|MX\$|S/\.?|PEN)' '$pyS*$pyD' r'[\p{Nd}.,]*(?:' '$pyS' r'*[kKmM])?'
    r'|' '$pyB$pyD' r'[\p{Nd}.,]*' '$pyS'
    r'*(?:usd|mxn|pen|eur|euros|soles|d[oó]lares|pesos|libras)' '$pyB)',
    ignoreCase: true,
  );

  static final RegExp _phone = pyRegex(
    '(?<!$pyW)' r'(?:\+?\p{Nd}{1,3}[' '$pySpaceClassBody' r'.\-]?)?'
    r'(?:\(\p{Nd}{2,4}\)[' '$pySpaceClassBody' r'.\-]?)?'
    r'\p{Nd}{3,4}[' '$pySpaceClassBody' r'.\-]?\p{Nd}{4}' '(?!$pyW)',
  );

  static final RegExp _maskedCard = pyRegex(
    r'(?:\*{2,}|X{2,}|x{2,})[' '$pySpaceClassBody' r'\-]*\p{Nd}{3,4}' '$pyB',
  );

  static final RegExp _longNumber = pyRegex('$pyB' r'\p{Nd}{6,}' '$pyB');

  static final RegExp _whitespace = pyRegex('$pyS+');

  static final RegExp _repeatToken = pyRegex(
    r'(<(?:URL|EMAIL|TEL|RFC|DINERO|NOMBRE|NUM)>)(?:' '$pyS' r'+\1)+',
  );

  /// Normaliza un correo para inferencia sin fugas de formato.
  String normalize(String texto) {
    if (texto.isEmpty) {
      return '';
    }

    var s = _htmlUnescape(texto);
    s = s.replaceAll(_excelCr, ' ');
    s = s.replaceAll(_invisibleChars, '');
    s = _nfkcNormalize(s);

    s = s.replaceAll(_emailTag, ' <EMAIL> ');
    s = s.replaceAll(_emailDefanged, ' <EMAIL> ');
    s = s.replaceAll(_urlScheme, ' <URL> ');
    s = s.replaceAll(_domainDefanged, ' <URL> ');
    s = s.replaceAll(_domainPlain, ' <URL> ');
    s = s.replaceAll(_telTag, ' <TEL> ');
    s = s.replaceAll(_rfcTag, ' <RFC> ');
    s = s.replaceAll(_money, ' <DINERO> ');
    s = s.replaceAll(_maskedCard, ' <NUM> ');
    s = s.replaceAll(_phone, ' <TEL> ');
    s = s.replaceAll(_longNumber, ' <NUM> ');

    s = s.replaceAll(_htmlTag, ' ');
    s = s.replaceAll('[.]', ' ');

    s = s.replaceAll(_whitespace, ' ').trim();
    return s.replaceAllMapped(_repeatToken, (Match m) => m[1]!);
  }

  /// Port de `html.unescape()` de Python (entidades HTML5 y referencias numéricas).
  String _htmlUnescape(String s) {
    if (!s.contains('&')) {
      return s;
    }
    return s.replaceAllMapped(_charref, (Match match) {
      final ref = match[1]!;
      if (ref.startsWith('#')) {
        final isHex = ref.length > 1 && (ref[1] == 'x' || ref[1] == 'X');
        final digits = (isHex ? ref.substring(2) : ref.substring(1)).replaceAll(
          RegExp(r';+$'),
          '',
        );
        final number = BigInt.parse(digits, radix: isHex ? 16 : 10);
        if (number <= BigInt.from(0x7fffffff)) {
          final replacement = _invalidCharrefs[number.toInt()];
          if (replacement != null) {
            return replacement;
          }
        }
        if (number > BigInt.from(0x10ffff) ||
            (number >= BigInt.from(0xd800) && number <= BigInt.from(0xdfff))) {
          return '\uFFFD';
        }
        final codepoint = number.toInt();
        if (_invalidCodepoints.contains(codepoint)) {
          return '';
        }
        return String.fromCharCode(codepoint);
      }

      final direct = _html5[ref];
      if (direct != null) {
        return direct;
      }
      final runes = ref.runes.toList(growable: false);
      for (var x = runes.length - 1; x > 1; x--) {
        final prefix = String.fromCharCodes(runes.sublist(0, x));
        final value = _html5[prefix];
        if (value != null) {
          return value + String.fromCharCodes(runes.sublist(x));
        }
      }
      return '&$ref';
    });
  }

  /// Aproxima `unicodedata.normalize('NFKC', s)`: mapeo por carácter + composición.
  String _nfkcNormalize(String s) {
    final mapped = StringBuffer();
    for (final rune in s.runes) {
      final replacement = _nfkc[rune];
      if (replacement != null) {
        mapped.write(replacement);
      } else {
        mapped.writeCharCode(rune);
      }
    }

    final runes = mapped.toString().runes.toList(growable: false);
    if (runes.isEmpty) {
      return '';
    }
    final composed = <int>[runes.first];
    for (var i = 1; i < runes.length; i++) {
      final current = runes[i];
      if (current >= 0x0300 && current < 0x0370) {
        final combined = _composition[_pairKey(composed.last, current)];
        if (combined != null) {
          composed[composed.length - 1] = combined;
          continue;
        }
      }
      composed.add(current);
    }
    return String.fromCharCodes(composed);
  }

  static int _pairKey(int base, int mark) => (base << 21) | mark;
}
