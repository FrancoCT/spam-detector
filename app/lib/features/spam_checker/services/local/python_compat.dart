/// Utilidades de regex y redondeo que replican la semántica de Python.
///
/// Python 3 trata `\w`, `\b`, `\d` y `\s` como clases Unicode, mientras que
/// en Dart (semántica JavaScript) son ASCII. Estas constantes permiten
/// escribir los mismos patrones del backend con resultados idénticos.
library;

import 'dart:typed_data';

/// Carácter de palabra Unicode (equivalente a `\w` de Python).
const String pyW = r'[\p{L}\p{N}_]';

/// Frontera de palabra Unicode (equivalente a `\b` de Python).
const String pyB =
    r'(?:(?<=[\p{L}\p{N}_])(?![\p{L}\p{N}_])|(?<![\p{L}\p{N}_])(?=[\p{L}\p{N}_]))';

/// Dígito decimal Unicode (equivalente a `\d` de Python).
const String pyD = r'\p{Nd}';

/// Espacio en blanco (equivalente a `\s` de Python, que incluye `\x1c-\x1f` y `\x85`).
const String pyS = r'[\s\x1c-\x1f\x85]';

/// Carácter que no es espacio (equivalente a `\S` de Python).
const String pyNotS = r'[^\s\x1c-\x1f\x85]';

/// Contenido de clase para espacios, útil dentro de `[...]` personalizados.
const String pySpaceClassBody = r'\s\x1c-\x1f\x85';

/// Crea un [RegExp] Unicode, opcionalmente sin distinguir mayúsculas.
RegExp pyRegex(String pattern, {bool ignoreCase = false}) {
  return RegExp(pattern, unicode: true, caseSensitive: !ignoreCase);
}

/// Replica `round(x, ndigits)` de Python (redondeo correcto, empates al par).
double pyRound(double value, int ndigits) {
  if (value.isNaN || value.isInfinite || value == 0) {
    return value;
  }

  final negative = value < 0;
  final (mantissa, exponent) = _decompose(value.abs());
  if (exponent >= 0) {
    return value;
  }

  final scale = BigInt.from(10).pow(ndigits);
  final numerator = mantissa * scale;
  final denominator = BigInt.one << -exponent;
  var quotient = numerator ~/ denominator;
  final remainder = numerator - (quotient * denominator);
  final twice = remainder * BigInt.two;

  if (twice > denominator || (twice == denominator && quotient.isOdd)) {
    quotient += BigInt.one;
  }

  final digits = quotient.toString().padLeft(ndigits + 1, '0');
  final splitAt = digits.length - ndigits;
  final text = ndigits == 0
      ? digits
      : '${digits.substring(0, splitAt)}.${digits.substring(splitAt)}';
  final result = double.parse(text);
  return negative ? -result : result;
}

/// Replica `round(x)` de Python (sin decimales, empates al par) y retorna un entero.
int pyRoundToInt(double value) {
  var rounded = value.roundToDouble();
  if ((value - rounded).abs() == 0.5) {
    rounded = 2.0 * (value / 2.0).roundToDouble();
  }
  return rounded.toInt();
}

/// Descompone un double positivo finito como `mantisa * 2^exponente` exacto.
(BigInt, int) _decompose(double value) {
  final data = ByteData(8)..setFloat64(0, value);
  final high = data.getUint32(0);
  final low = data.getUint32(4);
  final rawExponent = (high >> 20) & 0x7ff;
  final highMantissa = high & 0xfffff;

  var mantissa = (BigInt.from(highMantissa) << 32) | BigInt.from(low);
  int exponent;
  if (rawExponent == 0) {
    exponent = -1074;
  } else {
    mantissa |= BigInt.one << 52;
    exponent = rawExponent - 1075;
  }
  return (mantissa, exponent);
}
