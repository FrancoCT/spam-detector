"""Esquemas Pydantic tipados para las peticiones y respuestas de la API."""

from typing import Literal

from pydantic import BaseModel, Field


class CorreoRequest(BaseModel):
    """Cuerpo de entrada para analizar un correo individual."""

    texto: str = Field(..., description='Contenido completo del correo electrónico.')


class LoteCorreosRequest(BaseModel):
    """Cuerpo de entrada para analizar múltiples correos en una sola petición."""

    textos: list[str] = Field(
        ...,
        min_length=1,
        max_length=50,
        description='Lista de correos electrónicos a analizar (entre 1 y 50).',
    )


class PalabraContribucion(BaseModel):
    """Aporte individual de una palabra al puntaje lineal del SVM."""

    palabra: str
    tfidf: float
    peso_svm: float
    contribucion: float
    direccion: Literal['spam', 'no_spam']


class DesgloseSvm(BaseModel):
    """Desglose numérico del hiperplano lineal f(x) = w·x + b."""

    distancia_hiperplano: float
    sesgo_intercept: float
    suma_pro_spam: float
    suma_pro_no_spam: float
    puntaje_total: float


class CoberturaTexto(BaseModel):
    """Métricas de cobertura del vocabulario TF-IDF sobre el texto analizado."""

    total_palabras: int
    palabras_conocidas: int
    palabras_desconocidas: int
    porcentaje_cobertura: float
    confianza_limitada: bool


class AlertaRiesgo(BaseModel):
    """Señal estructural o heurística complementaria detectada en el correo."""

    codigo: str
    titulo: str
    detalle: str
    severidad: Literal['baja', 'media', 'alta']


class PrediccionResponse(BaseModel):
    """Respuesta completa del endpoint /predecir con explicabilidad SVM."""

    resultado: Literal['Spam', 'No Spam']
    probabilidad_spam: float
    nivel_riesgo: Literal['bajo', 'medio', 'alto', 'critico']
    idioma_estimado: Literal['es', 'en', 'mixto']
    tiempo_ms: float
    desglose_svm: DesgloseSvm
    palabras_spam: list[PalabraContribucion]
    palabras_no_spam: list[PalabraContribucion]
    palabras_resaltado: list[PalabraContribucion]
    cobertura: CoberturaTexto
    alertas: list[AlertaRiesgo]


class LotePrediccionResponse(BaseModel):
    """Respuesta agregada del endpoint /predecir/lote."""

    total: int
    total_spam: int
    total_no_spam: int
    resultados: list[PrediccionResponse]


class MetricasClase(BaseModel):
    """Precision, recall y F1-Score de una clase en el conjunto de prueba."""

    precision: float
    recall: float
    f1_score: float
    soporte: int


class MatrizConfusion(BaseModel):
    """Matriz de confusión 2x2 real evaluada sobre el conjunto de prueba."""

    verdaderos_negativos: int
    falsos_positivos: int
    falsos_negativos: int
    verdaderos_positivos: int
    total_pruebas: int
    metricas_no_spam: MetricasClase
    metricas_spam: MetricasClase


class ComparativaModelo(BaseModel):
    """Accuracy comparativo de los algoritmos evaluados en el proyecto."""

    modelo: str
    accuracy: float


class PalabraPesoGlobal(BaseModel):
    """Palabra con mayor peso global aprendido por el hiperplano SVM."""

    palabra: str
    peso: float


class ModeloInfoResponse(BaseModel):
    """Metadatos técnicos y métricas de evaluación del modelo SVM bilingüe."""

    nombre: str
    tipo_modelo: str
    kernel: str
    tamano_vocabulario: int
    vectores_soporte_no_spam: int
    vectores_soporte_spam: int
    total_vectores_soporte: int
    intercept: float
    accuracy_general: float
    accuracy_espanol: float
    accuracy_ingles: float
    matriz_confusion: MatrizConfusion
    comparativa_modelos: list[ComparativaModelo]
    top_palabras_spam: list[PalabraPesoGlobal]
    top_palabras_no_spam: list[PalabraPesoGlobal]
