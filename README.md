# Detector de correo Spam (SVM)

Ejercicio final — clasificación de emails en **Spam (1)** o **No Spam (0)** con un SVM de kernel lineal.

## Estructura
```
ml/ejercicio_spam.py         Las 3 funciones del enunciado (datos simulados de 3 características)
models/modelo_svm_sintetico.pkl   Modelo del ejercicio (Pipeline StandardScaler + SVC)
models/modelo_svm_spambase.pkl    Avance del compañero: SVC lineal entrenado con UCI Spambase (57 características)
models/scaler_spambase.pkl        StandardScaler de ese modelo (57 características)
backend/    API REST (FastAPI) que carga los modelos           (pendiente)
frontend/   Web para probar el detector                         (pendiente)
android/    App Android que consume la API                      (pendiente)
docs/       Informe y capturas                                  (pendiente)
```

## Cómo ejecutar
```bash
python -m venv .venv
source .venv/bin/activate        # Windows: .venv\Scripts\activate
pip install -r requirements.txt
python ml/ejercicio_spam.py
```

## Resultado actual
Exactitud en prueba (200 emails): **0.95** — precisión Spam 0.98, recall Spam 0.92.

## Notas
- Los modelos de Spambase necesitan 57 valores por correo (frecuencia de 48 palabras, 6 caracteres
  y 3 medidas de mayúsculas). Se pueden calcular a partir del texto del correo, eso lo hará el backend.
- Los `.pkl` se guardaron con scikit-learn 1.6.1; usa esa versión para evitar incompatibilidades.
