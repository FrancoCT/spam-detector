# API del Detector de Spam
# Recibe el texto de un correo y responde si es Spam o No Spam usando nuestro modelo SVM bilingüe.
#
# Para ejecutarla (desde la carpeta spam-detector):
#     uvicorn backend.main:app --reload
# Para probarla, abrir en el navegador:
#     http://127.0.0.1:8000/docs

import joblib
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel

# 1. Cargamos el modelo y el vectorizador (una sola vez, al iniciar la API)
modelo = joblib.load('models/modelo_svm_bilingue.pkl')
vectorizador = joblib.load('models/vectorizador_tfidf.pkl')

# 2. Creamos la API
app = FastAPI(title='Detector de Spam')

# 3. Permitimos que la app Flutter (u otra página) pueda llamar a la API
app.add_middleware(CORSMiddleware, allow_origins=['*'], allow_methods=['*'], allow_headers=['*'])


# 4. Definimos qué datos recibe la API: un correo con su texto
class Correo(BaseModel):
    texto: str


# 5. Ruta de prueba: sirve para comprobar que la API está encendida
@app.get('/')
def inicio():
    return {'mensaje': 'La API del Detector de Spam está funcionando'}


# 6. Ruta principal: recibe un correo y devuelve el resultado
@app.post('/predecir')
def predecir(correo: Correo):
    if correo.texto.strip() == '':                         # si el correo viene vacío, avisamos del error
        raise HTTPException(status_code=400, detail='El texto del correo está vacío')
    numeros = vectorizador.transform([correo.texto])       # texto -> números (TF-IDF)
    prob = modelo.predict_proba(numeros)[0][1]             # probabilidad de que sea spam
    return {
        'resultado': 'Spam' if prob >= 0.5 else 'No Spam',
        'probabilidad_spam': round(float(prob) * 100, 1),  # en porcentaje
    }
