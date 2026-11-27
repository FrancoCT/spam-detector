# Detector de correo Spam bilingüe (SVM)

Proyecto Aniversario · Inteligencia Artificial · Universidad Nacional de Ucayali.

Clasifica correos en **Spam (1)** o **No Spam (0)**, en **español e inglés**, con una Máquina de Soporte Vectorial (SVM).
El usuario comparte un correo desde Gmail a la app, la app lo envía a la API y la API responde con el resultado.

## Estructura
```
ml/ejercicio_spam.py                     Ejercicio del enunciado: 3 funciones con datos simulados
ml/entrenamiento_svm_bilingue.ipynb      Entrenamiento del modelo bilingüe (Google Colab)
models/modelo_svm_bilingue.pkl           Modelo SVM entrenado
models/vectorizador_tfidf.pkl            Convierte el texto del correo en números (TF-IDF)
backend/                                 API que recibe el correo y responde Spam / No Spam   (en desarrollo)
app/                                     App Flutter                                           (en desarrollo)
docs/                                    Informe y capturas                                    (en desarrollo)
```

## Resultados del modelo bilingüe
| | Accuracy |
|---|---|
| General | 93 % |
| Español | 91 % |
| Inglés | 97 % |

Comparación con los mismos datos: **SVM 93.4 %** · Random Forest 92.9 % · Perceptrón 91.9 %.

## Ejecutar el ejercicio
```bash
pip install -r requirements.txt
python ml/ejercicio_spam.py
```

## Datos
- **Enron Spam** (inglés) — `SetFit/enron_spam`, Hugging Face.
- **SpaPhish** (español) — Bustio-Martínez et al. (2026), Mendeley Data, DOI 10.17632/hz2d6gz7pc (CC BY 4.0).
- **spam_ham_spanish** (español) — `softecapps/spam_ham_spanish`, Hugging Face (Apache 2.0).

Los modelos se guardaron con **scikit-learn 1.6.1**.
