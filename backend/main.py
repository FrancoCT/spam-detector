"""API del Detector de Spam Bilingüe (SVM + TF-IDF).

Para ejecutarla (desde la carpeta spam-detector):
    uvicorn backend.main:app --reload
Documentación interactiva:
    http://127.0.0.1:8000/docs
"""

from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware

from .analyzer import SpamModelAnalyzer
from .schemas import (
    CorreoRequest,
    LoteCorreosRequest,
    LotePrediccionResponse,
    ModeloInfoResponse,
    PrediccionResponse,
)

# 1. Cargamos el analizador (modelo SVM y vectorizador TF-IDF) una sola vez al iniciar
analizador = SpamModelAnalyzer()

# 2. Creamos la API
app = FastAPI(
    title='Detector de Spam Bilingüe (SVM)',
    description=(
        'Clasifica correos en Spam o No Spam (español e inglés) y devuelve '
        'explicabilidad matemática del hiperplano SVM, cobertura y señales de riesgo.'
    ),
    version='2.0.0',
)

# 3. Permitimos que la app Flutter (móvil/web) pueda consumir la API
app.add_middleware(
    CORSMiddleware,
    allow_origins=['*'],
    allow_methods=['*'],
    allow_headers=['*'],
)


@app.get('/')
def inicio() -> dict[str, str]:
    """Ruta de verificación de salud de la API."""
    return {
        'estado': 'ok',
        'mensaje': 'La API del Detector de Spam está funcionando',
        'version': '2.0.0',
    }


@app.post('/predecir', response_model=PrediccionResponse)
def predecir(correo: CorreoRequest) -> PrediccionResponse:
    """Clasifica un correo y retorna el desglose completo del cálculo SVM."""
    if correo.texto.strip() == '':
        raise HTTPException(
            status_code=400,
            detail='El texto del correo está vacío',
        )
    return analizador.analizar(correo.texto)


@app.post('/predecir/lote', response_model=LotePrediccionResponse)
def predecir_lote(lote: LoteCorreosRequest) -> LotePrediccionResponse:
    """Analiza múltiples correos en una sola petición y retorna el resumen."""
    resultados: list[PrediccionResponse] = []
    for indice, texto in enumerate(lote.textos):
        if texto.strip() == '':
            raise HTTPException(
                status_code=400,
                detail=f'El correo en la posición {indice} está vacío',
            )
        resultados.append(analizador.analizar(texto))

    total_spam = sum(1 for item in resultados if item.resultado == 'Spam')
    total_no_spam = len(resultados) - total_spam

    return LotePrediccionResponse(
        total=len(resultados),
        total_spam=total_spam,
        total_no_spam=total_no_spam,
        resultados=resultados,
    )


@app.get('/modelo/info', response_model=ModeloInfoResponse)
def modelo_info() -> ModeloInfoResponse:
    """Retorna la ficha técnica del SVM, matriz de confusión y comparativa."""
    return analizador.obtener_info_modelo()
