"""Motor de inferencia y explicabilidad para el modelo SVM bilingüe."""

from __future__ import annotations

from pathlib import Path
import re
import time
from typing import Literal

import joblib
import numpy as np
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.svm import SVC

from .schemas import (
    AlertaRiesgo,
    CoberturaTexto,
    ComparativaModelo,
    DesgloseSvm,
    MatrizConfusion,
    MetricasClase,
    ModeloInfoResponse,
    PalabraContribucion,
    PalabraPesoGlobal,
    PrediccionResponse,
)

BASE_DIR = Path(__file__).resolve().parent.parent
MODEL_PATH = BASE_DIR / 'models' / 'modelo_svm_bilingue.pkl'
VECTORIZER_PATH = BASE_DIR / 'models' / 'vectorizador_tfidf.pkl'

_URL_PATTERN = re.compile(r'https?://\S+|www\.\S+', re.IGNORECASE)
_INSECURE_HTTP_PATTERN = re.compile(r'http://\S+', re.IGNORECASE)
_SHORTENER_PATTERN = re.compile(
    r'\b(?:bit\.ly|tinyurl\.com|t\.co|goo\.gl|cutt\.ly|ow\.ly|rb\.gy|shorturl\.at)\b',
    re.IGNORECASE,
)
_URGENCY_PATTERN = re.compile(
    r'\b(?:urgente|inmediato|bloquead[oa]|suspendid[oa]|verifica(?:r|ción)?|'
    r'actualiza(?:r)?|últim[oa]\s+aviso|ultima\s+alerta|premio|ganaste|ganador|'
    r'urgent|immediately|suspended|blocked|verify|winner|claim\s+your|prize|free)\b',
    re.IGNORECASE,
)
_MONEY_PATTERN = re.compile(
    r'(?:\$\s?\d+|€\s?\d+|S/\s?\d+|\b(?:usd|dólares|dolares|euros|transferencia|'
    r'banco|bancari[oa]|cuenta|factura|reembolso|bitcoin|cripto|payment|invoice|bank)\b)',
    re.IGNORECASE,
)

_SPANISH_MARKERS = frozenset({
    'el', 'la', 'los', 'las', 'de', 'del', 'que', 'en', 'por', 'para', 'con',
    'una', 'uno', 'su', 'sus', 'tu', 'tus', 'hola', 'gracias', 'cuenta',
    'correo', 'haz', 'aqui', 'favor', 'este', 'esta', 'como', 'mas', 'pero',
})
_ENGLISH_MARKERS = frozenset({
    'the', 'and', 'for', 'that', 'with', 'you', 'your', 'this', 'from', 'have',
    'will', 'please', 'click', 'here', 'account', 'hello', 'thanks', 'meeting',
    'free', 'won', 'are', 'not', 'but', 'our', 'can', 'has',
})


class SpamModelAnalyzer:
    """Carga el modelo SVM + TF-IDF y calcula predicciones con explicabilidad."""

    def __init__(
        self,
        model_path: Path = MODEL_PATH,
        vectorizer_path: Path = VECTORIZER_PATH,
    ) -> None:
        self.modelo: SVC = joblib.load(model_path)
        self.vectorizador: TfidfVectorizer = joblib.load(vectorizer_path)
        self._coef: np.ndarray = np.asarray(self.modelo.coef_.toarray()[0], dtype=float)
        self._intercept: float = float(self.modelo.intercept_[0])
        self._feature_names: np.ndarray = self.vectorizador.get_feature_names_out()
        self._vocabulary: dict[str, int] = dict(self.vectorizador.vocabulary_)
        self._text_analyzer = self.vectorizador.build_analyzer()

        # Precalcula el top global de palabras aprendidas para /modelo/info
        sorted_indices = np.argsort(self._coef)
        self._top_global_no_spam = [
            PalabraPesoGlobal(
                palabra=str(self._feature_names[idx]),
                peso=round(float(self._coef[idx]), 4),
            )
            for idx in sorted_indices[:10]
        ]
        self._top_global_spam = [
            PalabraPesoGlobal(
                palabra=str(self._feature_names[idx]),
                peso=round(float(self._coef[idx]), 4),
            )
            for idx in sorted_indices[-10:][::-1]
        ]

    def analizar(self, texto: str) -> PrediccionResponse:
        """Analiza un correo y retorna predicción, explicabilidad SVM y alertas."""
        inicio = time.perf_counter()

        vector = self.vectorizador.transform([texto])
        probabilidad = float(self.modelo.predict_proba(vector)[0][1])
        probabilidad_pct = round(probabilidad * 100.0, 1)
        resultado: Literal['Spam', 'No Spam'] = 'Spam' if probabilidad >= 0.5 else 'No Spam'
        distancia = float(self.modelo.decision_function(vector)[0])

        contribuciones = self._calcular_contribuciones(vector)
        palabras_spam = sorted(
            (item for item in contribuciones if item.contribucion > 0),
            key=lambda item: item.contribucion,
            reverse=True,
        )
        palabras_no_spam = sorted(
            (item for item in contribuciones if item.contribucion < 0),
            key=lambda item: item.contribucion,
        )

        suma_pro_spam = sum(item.contribucion for item in palabras_spam)
        suma_pro_no_spam = sum(item.contribucion for item in palabras_no_spam)
        puntaje_total = self._intercept + suma_pro_spam + suma_pro_no_spam

        cobertura = self._calcular_cobertura(texto)
        idioma = self._estimar_idioma(texto)
        alertas = self._detectar_alertas(texto, cobertura)
        nivel_riesgo = self._clasificar_nivel_riesgo(probabilidad_pct)

        # Palabras ordenadas por magnitud de impacto para el mapa de calor en UI
        palabras_resaltado = sorted(
            contribuciones,
            key=lambda item: abs(item.contribucion),
            reverse=True,
        )[:40]

        tiempo_ms = round((time.perf_counter() - inicio) * 1000.0, 2)

        return PrediccionResponse(
            resultado=resultado,
            probabilidad_spam=probabilidad_pct,
            nivel_riesgo=nivel_riesgo,
            idioma_estimado=idioma,
            tiempo_ms=tiempo_ms,
            desglose_svm=DesgloseSvm(
                distancia_hiperplano=round(distancia, 4),
                sesgo_intercept=round(self._intercept, 4),
                suma_pro_spam=round(suma_pro_spam, 4),
                suma_pro_no_spam=round(suma_pro_no_spam, 4),
                puntaje_total=round(puntaje_total, 4),
            ),
            palabras_spam=palabras_spam[:8],
            palabras_no_spam=palabras_no_spam[:8],
            palabras_resaltado=palabras_resaltado,
            cobertura=cobertura,
            alertas=alertas,
        )

    def obtener_info_modelo(self) -> ModeloInfoResponse:
        """Retorna ficha técnica real del modelo cargado y sus métricas de evaluación."""
        soporte_no_spam = int(self.modelo.n_support_[0])
        soporte_spam = int(self.modelo.n_support_[1])

        return ModeloInfoResponse(
            nombre='Detector de Spam Bilingüe (SVM)',
            tipo_modelo=type(self.modelo).__name__,
            kernel=str(self.modelo.kernel),
            tamano_vocabulario=len(self._vocabulary),
            vectores_soporte_no_spam=soporte_no_spam,
            vectores_soporte_spam=soporte_spam,
            total_vectores_soporte=soporte_no_spam + soporte_spam,
            intercept=round(self._intercept, 4),
            accuracy_general=93.4,
            accuracy_espanol=91.0,
            accuracy_ingles=97.1,
            matriz_confusion=MatrizConfusion(
                verdaderos_negativos=355,
                falsos_positivos=26,
                falsos_negativos=26,
                verdaderos_positivos=382,
                total_pruebas=789,
                metricas_no_spam=MetricasClase(
                    precision=93.0,
                    recall=93.0,
                    f1_score=93.0,
                    soporte=381,
                ),
                metricas_spam=MetricasClase(
                    precision=94.0,
                    recall=94.0,
                    f1_score=94.0,
                    soporte=408,
                ),
            ),
            comparativa_modelos=[
                ComparativaModelo(modelo='SVM (Lineal)', accuracy=93.4),
                ComparativaModelo(modelo='Random Forest', accuracy=92.9),
                ComparativaModelo(modelo='Perceptrón', accuracy=91.9),
            ],
            top_palabras_spam=self._top_global_spam,
            top_palabras_no_spam=self._top_global_no_spam,
        )

    def _calcular_contribuciones(self, vector) -> list[PalabraContribucion]:
        """Calcula x_i * w_i para cada palabra presente en el correo."""
        row = vector.tocoo()
        contribuciones: list[PalabraContribucion] = []
        for col_idx, tfidf_val in zip(row.col, row.data):
            peso = float(self._coef[col_idx])
            tfidf_f = float(tfidf_val)
            aporte = tfidf_f * peso
            if abs(aporte) < 1e-6:
                continue
            contribuciones.append(
                PalabraContribucion(
                    palabra=str(self._feature_names[col_idx]),
                    tfidf=round(tfidf_f, 4),
                    peso_svm=round(peso, 4),
                    contribucion=round(aporte, 4),
                    direccion='spam' if aporte > 0 else 'no_spam',
                )
            )
        return contribuciones

    def _calcular_cobertura(self, texto: str) -> CoberturaTexto:
        """Evalúa cuántos tokens del texto pertenecen al vocabulario entrenado."""
        tokens: list[str] = self._text_analyzer(texto)
        total = len(tokens)
        conocidas = sum(1 for token in tokens if token in self._vocabulary)
        desconocidas = max(0, total - conocidas)
        porcentaje = round((conocidas / total) * 100.0, 1) if total > 0 else 0.0
        confianza_limitada = conocidas < 3 or porcentaje < 40.0

        return CoberturaTexto(
            total_palabras=total,
            palabras_conocidas=conocidas,
            palabras_desconocidas=desconocidas,
            porcentaje_cobertura=porcentaje,
            confianza_limitada=confianza_limitada,
        )

    def _estimar_idioma(self, texto: str) -> Literal['es', 'en', 'mixto']:
        """Estima si el correo está mayoritariamente en español, inglés o mixto."""
        tokens = self._text_analyzer(texto)
        es_hits = sum(1 for token in tokens if token in _SPANISH_MARKERS)
        en_hits = sum(1 for token in tokens if token in _ENGLISH_MARKERS)

        if es_hits == 0 and en_hits == 0:
            return 'es'
        if es_hits > en_hits * 1.5:
            return 'es'
        if en_hits > es_hits * 1.5:
            return 'en'
        return 'mixto'

    @staticmethod
    def _clasificar_nivel_riesgo(
        probabilidad_pct: float,
    ) -> Literal['bajo', 'medio', 'alto', 'critico']:
        if probabilidad_pct < 30.0:
            return 'bajo'
        if probabilidad_pct < 55.0:
            return 'medio'
        if probabilidad_pct < 85.0:
            return 'alto'
        return 'critico'

    @staticmethod
    def _detectar_alertas(
        texto: str,
        cobertura: CoberturaTexto,
    ) -> list[AlertaRiesgo]:
        """Detecta banderas rojas estructurales complementarias al SVM."""
        alertas: list[AlertaRiesgo] = []

        urls = _URL_PATTERN.findall(texto)
        if _SHORTENER_PATTERN.search(texto):
            alertas.append(
                AlertaRiesgo(
                    codigo='url_acortada',
                    titulo='Enlace acortado detectado',
                    detalle='Los enlaces acortados ocultan el dominio real de destino.',
                    severidad='alta',
                )
            )
        elif _INSECURE_HTTP_PATTERN.search(texto):
            alertas.append(
                AlertaRiesgo(
                    codigo='http_inseguro',
                    titulo='Enlace HTTP sin cifrado',
                    detalle='Contiene una dirección http:// que no usa HTTPS.',
                    severidad='media',
                )
            )
        elif len(urls) >= 2:
            alertas.append(
                AlertaRiesgo(
                    codigo='multiples_enlaces',
                    titulo=f'Múltiples enlaces ({len(urls)})',
                    detalle='El mensaje incluye varios enlaces externos.',
                    severidad='baja',
                )
            )

        letras = [ch for ch in texto if ch.isalpha()]
        if len(letras) >= 20:
            mayus_ratio = sum(1 for ch in letras if ch.isupper()) / len(letras)
            if mayus_ratio >= 0.35:
                alertas.append(
                    AlertaRiesgo(
                        codigo='exceso_mayusculas',
                        titulo='Uso excesivo de mayúsculas',
                        detalle=f'El {round(mayus_ratio * 100)} % de las letras está en mayúsculas.',
                        severidad='media',
                    )
                )

        if texto.count('!') >= 3 or texto.count('¡') >= 2:
            alertas.append(
                AlertaRiesgo(
                    codigo='exclamaciones',
                    titulo='Tono enfático o alarmista',
                    detalle='Abundancia de signos de exclamación frecuentes en spam.',
                    severidad='baja',
                )
            )

        urgencia = _URGENCY_PATTERN.findall(texto)
        if urgencia:
            alertas.append(
                AlertaRiesgo(
                    codigo='urgencia_phishing',
                    titulo='Lenguaje de urgencia o premio',
                    detalle='Usa términos típicos de presión o reclamo de premios.',
                    severidad='alta' if len(urgencia) >= 2 else 'media',
                )
            )

        if _MONEY_PATTERN.search(texto):
            alertas.append(
                AlertaRiesgo(
                    codigo='senales_financieras',
                    titulo='Mención financiera o bancaria',
                    detalle='Contiene referencias a pagos, cuentas bancarias o dinero.',
                    severidad='media',
                )
            )

        if cobertura.confianza_limitada:
            alertas.append(
                AlertaRiesgo(
                    codigo='cobertura_baja',
                    titulo='Confianza limitada por texto breve',
                    detalle=(
                        f'Solo {cobertura.palabras_conocidas} de '
                        f'{cobertura.total_palabras} palabras están en el vocabulario.'
                    ),
                    severidad='baja',
                )
            )

        return alertas
