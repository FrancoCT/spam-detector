"""Normalización de texto de correos en español para entrenamiento e inferencia.

Unifica URLs, correos, teléfonos, montos y números largos en tokens estándar
(<URL>, <EMAIL>, <TEL>, <DINERO>, <RFC>, <NUM>) y elimina artefactos HTML o
caracteres invisibles usados en ofuscación.
"""

from __future__ import annotations

import html
import re
import unicodedata

# Caracteres invisibles frecuentes en ofuscación de spam
_INVISIBLE_CHARS_RE = re.compile(
    r'[\u00ad\u034f\u061c\u115f\u1160\u17b4\u17b5\u180e'
    r'\u200b-\u200f\u202a-\u202e\u2060-\u206f\ufeff'
    r'\U0001d173-\U0001d17a]'
)

# Artefactos de exportación Excel/HTML
_EXCEL_CR_RE = re.compile(r'_x000[dDaA]_')
_HTML_TAG_RE = re.compile(
    r'<(?!(?:URL|EMAIL|TEL|RFC|DINERO|NOMBRE|NUM)\b)[^>]{1,120}>'
)

# Emails reales y desactivados (defanged)
_EMAIL_DEFANGED_RE = re.compile(
    r'\b[\w.+-]+(?:\s*\[at\]\s*|@)[\w-]+(?:\[\.\]|\.)[\w.\[\]-]+\b',
    re.IGNORECASE,
)
_EMAIL_TAG_RE = re.compile(r'<\s*EMAIL\s*>', re.IGNORECASE)

# URLs reales y desactivadas
_URL_SCHEME_RE = re.compile(
    r'(?:hxxps?|https?|ftp)://\S+|www(?:\[\.\]|\.)\S+',
    re.IGNORECASE,
)
_DOMAIN_DEFANGED_RE = re.compile(
    r'\b[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?(?:\[\.\][a-z0-9-]{2,})+(?:/\S*)?',
    re.IGNORECASE,
)
_DOMAIN_PLAIN_RE = re.compile(
    r'\b[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?\.'
    r'(?:com|net|org|mx|es|ru|cn|uk|de|br|fr|it|in|au|ca|info|biz|xyz|top|tk|ml|ga|cf|gq|'
    r'site|online|shop|click|ly|gy|gl|co|io|me|tv|us|pe|ar|cl|ve|do|pl|cz|nl|at|ch|be|se|'
    r'jp|vn|id|my|sg|hk|tw|za|ke|ng|tz|eg|ma|ir|pk|bd|ua|by|ro|hu|tr|eu|gov|edu|gob)'
    r'(?:\.[a-z]{2})?(?:/\S*)?\b',
    re.IGNORECASE,
)

# Marcadores financieros, teléfonos y números largos de cuenta/operación
_TEL_TAG_RE = re.compile(r'<\s*TELEFONO\s*>\d*', re.IGNORECASE)
_RFC_TAG_RE = re.compile(r'<\s*RFC\s*>', re.IGNORECASE)
_MONEY_RE = re.compile(
    r'(?:(?:\$|€|£|US\$|MX\$|S/\.?|PEN)\s*\d[\d.,]*(?:\s*[kKmM])?'
    r'|\b\d[\d.,]*\s*(?:usd|mxn|pen|eur|euros|soles|d[oó]lares|pesos|libras)\b)',
    re.IGNORECASE,
)
_PHONE_RE = re.compile(
    r'(?<!\w)(?:\+?\d{1,3}[\s.-]?)?(?:\(\d{2,4}\)[\s.-]?)?\d{3,4}[\s.-]?\d{4}(?!\w)'
)
_MASKED_CARD_RE = re.compile(r'(?:\*{2,}|X{2,}|x{2,})[\s-]*\d{3,4}\b')
_LONG_NUMBER_RE = re.compile(r'\b\d{6,}\b')

_WHITESPACE_RE = re.compile(r'\s+')
_REPEAT_TOKEN_RE = re.compile(
    r'(<(?:URL|EMAIL|TEL|RFC|DINERO|NOMBRE|NUM)>)(?:\s+\1)+'
)


def normalizar_texto(texto: str) -> str:
    """Normaliza un correo para entrenamiento o inferencia sin fugas de formato."""
    if not texto:
        return ''

    s = html.unescape(texto)
    s = _EXCEL_CR_RE.sub(' ', s)
    s = _INVISIBLE_CHARS_RE.sub('', s)
    s = unicodedata.normalize('NFKC', s)

    s = _EMAIL_TAG_RE.sub(' <EMAIL> ', s)
    s = _EMAIL_DEFANGED_RE.sub(' <EMAIL> ', s)
    s = _URL_SCHEME_RE.sub(' <URL> ', s)
    s = _DOMAIN_DEFANGED_RE.sub(' <URL> ', s)
    s = _DOMAIN_PLAIN_RE.sub(' <URL> ', s)
    s = _TEL_TAG_RE.sub(' <TEL> ', s)
    s = _RFC_TAG_RE.sub(' <RFC> ', s)
    s = _MONEY_RE.sub(' <DINERO> ', s)
    s = _MASKED_CARD_RE.sub(' <NUM> ', s)
    s = _PHONE_RE.sub(' <TEL> ', s)
    s = _LONG_NUMBER_RE.sub(' <NUM> ', s)

    s = _HTML_TAG_RE.sub(' ', s)
    s = s.replace('[.]', ' ')

    s = _WHITESPACE_RE.sub(' ', s).strip()
    s = _REPEAT_TOKEN_RE.sub(r'\1', s)
    return s
