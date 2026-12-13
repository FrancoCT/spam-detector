"""Entrena y evalúa el modelo SVM lineal en español con datos limpios.

Combina:
  - ml/data/spearphish_limpio.csv  (spam/phishing + legítimos corregidos)
  - ml/data/ham_personal_train.csv (correos legítimos reales anonimizados)

Evalúa:
  - Holdout estratificado 20% (precision, recall, F1, matriz de confusión)
  - Tasa de falsos positivos en ml/data/ham_personal_test.csv (300 correos no vistos)

Exporta en models/:
  - modelo_svm_bilingue.pkl
  - vectorizador_tfidf.pkl
  - metricas_modelo.json

Uso:
    .venv/Scripts/python.exe ml/entrenar_espanol.py
"""

from __future__ import annotations

import csv
import json
from pathlib import Path
import sys

import joblib
import numpy as np
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.metrics import (
    accuracy_score,
    confusion_matrix,
    f1_score,
    precision_recall_fscore_support,
)
from sklearn.model_selection import StratifiedKFold, cross_val_score, train_test_split
from sklearn.svm import SVC

BASE_DIR = Path(__file__).resolve().parent.parent
if str(BASE_DIR) not in sys.path:
    sys.path.insert(0, str(BASE_DIR))

from backend.text_normalizer import normalizar_texto  # noqa: E402

SPEARPHISH_CSV = BASE_DIR / 'ml' / 'data' / 'spearphish_limpio.csv'
HAM_TRAIN_CSV = BASE_DIR / 'ml' / 'data' / 'ham_personal_train.csv'
HAM_TEST_CSV = BASE_DIR / 'ml' / 'data' / 'ham_personal_test.csv'

MODELS_DIR = BASE_DIR / 'models'
MODEL_PATH = MODELS_DIR / 'modelo_svm_bilingue.pkl'
VECTORIZER_PATH = MODELS_DIR / 'vectorizador_tfidf.pkl'
METRICS_PATH = MODELS_DIR / 'metricas_modelo.json'

RANDOM_STATE = 42


def cargar_csv(path: Path) -> tuple[list[str], list[int]]:
    """Carga columnas texto y spam de un CSV y aplica normalizar_texto()."""
    textos: list[str] = []
    etiquetas: list[int] = []
    with open(path, encoding='utf-8', newline='') as f:
        for row in csv.DictReader(f):
            texto = normalizar_texto(row['texto'])
            if not texto:
                continue
            textos.append(texto)
            etiquetas.append(int(row['spam']))
    return textos, etiquetas


def crear_vectorizador() -> TfidfVectorizer:
    """Crea TfidfVectorizer con bigramas y soporte para tokens <url>, <dinero>, etc."""
    return TfidfVectorizer(
        lowercase=True,
        token_pattern=r'(?u)(?:<[a-z]+>|\b\w\w+\b)',
        ngram_range=(1, 2),
        sublinear_tf=True,
        min_df=2,
        max_df=0.95,
        max_features=20000,
    )


def seleccionar_mejor_c(
    x_train_vec,
    y_train: np.ndarray,
    candidatos_c: tuple[float, ...] = (0.25, 0.5, 1.0, 2.0),
) -> tuple[float, dict[float, float]]:
    """Elige el mejor hiperparámetro C con validación cruzada estratificada (5 folds)."""
    cv = StratifiedKFold(n_splits=5, shuffle=True, random_state=RANDOM_STATE)
    resultados: dict[float, float] = {}
    for c_val in candidatos_c:
        clf = SVC(
            kernel='linear',
            C=c_val,
            class_weight='balanced',
            random_state=RANDOM_STATE,
        )
        scores = cross_val_score(clf, x_train_vec, y_train, cv=cv, scoring='f1')
        resultados[c_val] = float(np.mean(scores))
    mejor_c = max(resultados, key=resultados.__getitem__)
    return mejor_c, resultados


def entrenar_y_evaluar() -> dict[str, object]:
    """Ejecuta el pipeline completo de entrenamiento, evaluación y exportación."""
    x_spear, y_spear = cargar_csv(SPEARPHISH_CSV)
    x_ham, y_ham = cargar_csv(HAM_TRAIN_CSV)
    x_ext_ham, _ = cargar_csv(HAM_TEST_CSV)

    textos = x_spear + x_ham
    etiquetas = np.array(y_spear + y_ham, dtype=int)

    x_train, x_test, y_train, y_test = train_test_split(
        textos,
        etiquetas,
        test_size=0.20,
        stratify=etiquetas,
        random_state=RANDOM_STATE,
    )

    vec_eval = crear_vectorizador()
    x_train_vec = vec_eval.fit_transform(x_train)
    x_test_vec = vec_eval.transform(x_test)

    mejor_c, cv_scores = seleccionar_mejor_c(x_train_vec, y_train)

    # 1. Evaluar SVM lineal óptimo en el holdout 20%
    svm_eval = SVC(
        kernel='linear',
        C=mejor_c,
        probability=True,
        class_weight='balanced',
        random_state=RANDOM_STATE,
    )
    svm_eval.fit(x_train_vec, y_train)
    y_pred_svm = svm_eval.predict(x_test_vec)

    acc_svm = round(float(accuracy_score(y_test, y_pred_svm)) * 100.0, 1)
    f1_svm = round(float(f1_score(y_test, y_pred_svm)) * 100.0, 1)
    tn, fp, fn, tp = (int(v) for v in confusion_matrix(y_test, y_pred_svm).ravel())
    prec, rec, f1_cls, sup = precision_recall_fscore_support(
        y_test,
        y_pred_svm,
        labels=[0, 1],
        zero_division=0,
    )

    # 2. Reentrenar modelo final de producción con el 100% de train (4,353 correos)
    vec_final = crear_vectorizador()
    x_all_vec = vec_final.fit_transform(textos)
    svm_final = SVC(
        kernel='linear',
        C=mejor_c,
        probability=True,
        class_weight='balanced',
        random_state=RANDOM_STATE,
    )
    svm_final.fit(x_all_vec, etiquetas)

    # 3. Prueba externa de falsos positivos en los 300 correos legítimos no vistos
    x_ext_vec = vec_final.transform(x_ext_ham)
    ext_probs = svm_final.predict_proba(x_ext_vec)[:, 1]
    ext_fp_50 = int(np.sum(ext_probs >= 0.50))
    ext_fp_rate = round((ext_fp_50 / len(x_ext_ham)) * 100.0, 2)

    MODELS_DIR.mkdir(parents=True, exist_ok=True)
    joblib.dump(svm_final, MODEL_PATH)
    joblib.dump(vec_final, VECTORIZER_PATH)

    metricas: dict[str, object] = {
        'nombre': 'Detector de Spam Español (SVM Lineal)',
        'mejor_c': mejor_c,
        'cv_f1_por_c': {str(k): round(v * 100.0, 2) for k, v in cv_scores.items()},
        'total_entrenamiento': len(textos),
        'spam_entrenamiento': int(np.sum(etiquetas == 1)),
        'no_spam_entrenamiento': int(np.sum(etiquetas == 0)),
        'accuracy_general': acc_svm,
        'accuracy_espanol': acc_svm,
        'accuracy_ingles': 0.0,
        'f1_spam': f1_svm,
        'matriz_confusion': {
            'verdaderos_negativos': tn,
            'falsos_positivos': fp,
            'falsos_negativos': fn,
            'verdaderos_positivos': tp,
            'total_pruebas': int(len(y_test)),
            'metricas_no_spam': {
                'precision': round(float(prec[0]) * 100.0, 1),
                'recall': round(float(rec[0]) * 100.0, 1),
                'f1_score': round(float(f1_cls[0]) * 100.0, 1),
                'soporte': int(sup[0]),
            },
            'metricas_spam': {
                'precision': round(float(prec[1]) * 100.0, 1),
                'recall': round(float(rec[1]) * 100.0, 1),
                'f1_score': round(float(f1_cls[1]) * 100.0, 1),
                'soporte': int(sup[1]),
            },
        },
        'comparativa_modelos': [],
        'prueba_externa_ham': {
            'total': len(x_ext_ham),
            'falsos_positivos': ext_fp_50,
            'tasa_falsos_positivos_pct': ext_fp_rate,
        },
    }

    with open(METRICS_PATH, 'w', encoding='utf-8') as f:
        json.dump(metricas, f, ensure_ascii=False, indent=2)

    return metricas


if __name__ == '__main__':
    res = entrenar_y_evaluar()
    print('=== Entrenamiento completado ===')
    print(f"Total entrenamiento: {res['total_entrenamiento']} (spam={res['spam_entrenamiento']}, ham={res['no_spam_entrenamiento']})")
    print(f"Mejor C (CV F1): {res['mejor_c']} -> {res['cv_f1_por_c']}")
    print(f"Holdout 20% Accuracy: {res['accuracy_general']}% | F1 Spam: {res['f1_spam']}%")
    print(f"Matriz de confusión: {res['matriz_confusion']}")
    print(f"Prueba externa ham (300 correos reales no vistos): {res['prueba_externa_ham']}")
    print(f'Artefactos guardados en: {MODELS_DIR}')
