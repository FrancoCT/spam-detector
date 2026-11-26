"""
Ejercicio final: Detectar correo electrónico spam (Spam = 1 / No Spam = 0).

Implementa las 3 funciones que pide el enunciado:
    1. generar_datos_emails(num_muestras)
    2. entrenar_modelo_svm(datos, etiquetas)
    3. predecir_email(modelo, longitud_mensaje, frecuencia_palabra_clave, cantidad_enlaces)

Además guarda el modelo entrenado en models/modelo_svm_sintetico.pkl
para que lo use el backend (API) y, a través de él, la web y la app Android.
"""
from pathlib import Path

import joblib
import numpy as np
from sklearn.metrics import accuracy_score, classification_report, confusion_matrix
from sklearn.model_selection import train_test_split
from sklearn.pipeline import make_pipeline
from sklearn.preprocessing import StandardScaler
from sklearn.svm import SVC

RUTA_MODELO = Path(__file__).resolve().parent.parent / "models" / "modelo_svm_sintetico.pkl"


def generar_datos_emails(num_muestras):
    """Genera emails ficticios con 3 características y su etiqueta.

    Características:
        longitud_mensaje          -> entero entre 50 y 500 caracteres
        frecuencia_palabra_clave  -> decimal entre 0 y 1
        cantidad_enlaces          -> entero entre 0 y 10

    Etiqueta (1 = Spam, 0 = No Spam): se calcula con una regla lógica
    (mucha palabra clave + muchos enlaces + mensaje corto = más spam)
    y se añade un 5 % de ruido para que el problema no sea trivial.
    """
    np.random.seed(42)

    # Características: longitud del mensaje, frecuencia de palabra clave, cantidad de enlaces
    longitud_mensaje = np.random.randint(50, 501, num_muestras)
    frecuencia_palabra_clave = np.random.uniform(0, 1, num_muestras)
    cantidad_enlaces = np.random.randint(0, 11, num_muestras)

    # Etiquetas: 1 = Spam, 0 = No Spam
    puntaje = (
        0.5 * frecuencia_palabra_clave
        + 0.4 * (cantidad_enlaces / 10)
        + 0.1 * (1 - (longitud_mensaje - 50) / 450)
    )
    etiquetas = (puntaje > 0.5).astype(int)
    ruido = np.random.rand(num_muestras) < 0.05
    etiquetas[ruido] = 1 - etiquetas[ruido]

    # Organizar datos en un arreglo (n, 3)
    datos = np.column_stack((longitud_mensaje, frecuencia_palabra_clave, cantidad_enlaces))
    return datos, etiquetas


def entrenar_modelo_svm(datos, etiquetas):
    """Entrena un SVM con kernel lineal y muestra su rendimiento en prueba.

    Se usa un Pipeline (StandardScaler + SVC) porque las variables tienen
    escalas muy distintas (longitud hasta 500 vs frecuencia hasta 1) y el
    SVM es sensible a eso. Así el escalado viaja junto con el modelo.
    """
    # Dividir los datos en conjunto de entrenamiento y prueba
    X_train, X_test, y_train, y_test = train_test_split(
        datos, etiquetas, test_size=0.2, random_state=42, stratify=etiquetas
    )

    # Crear el modelo SVM con un kernel lineal
    modelo = make_pipeline(StandardScaler(), SVC(kernel="linear", probability=True, random_state=42))

    # Entrenar el modelo
    modelo.fit(X_train, y_train)

    # Imprimir la precisión en el conjunto de prueba
    y_pred = modelo.predict(X_test)
    print(f"Precisión del modelo en prueba: {accuracy_score(y_test, y_pred):.2f}")
    print("Matriz de confusión:\n", confusion_matrix(y_test, y_pred))
    print("Reporte de clasificación:\n",
          classification_report(y_test, y_pred, target_names=["No Spam", "Spam"]))
    return modelo


def predecir_email(modelo, longitud_mensaje, frecuencia_palabra_clave, cantidad_enlaces):
    """Devuelve 'Spam' o 'No Spam' para un email nuevo."""
    # Crear un arreglo con las características del nuevo email
    nuevo_email = np.array([[longitud_mensaje, frecuencia_palabra_clave, cantidad_enlaces]])

    # Realizar la predicción
    prediccion = modelo.predict(nuevo_email)[0]

    # Devolver el resultado como texto
    return "Spam" if prediccion == 1 else "No Spam"


if __name__ == "__main__":
    # Generar datos de emails
    datos, etiquetas = generar_datos_emails(1000)
    print("Primeros 5 emails [longitud, frecuencia, enlaces] -> etiqueta")
    for fila, etiqueta in zip(datos[:5], etiquetas[:5]):
        print(f"  {fila[0]:.0f}, {fila[1]:.2f}, {fila[2]:.0f} -> {etiqueta}")
    print(f"Proporción de spam: {etiquetas.mean():.0%}\n")

    # Entrenar el modelo SVM
    modelo = entrenar_modelo_svm(datos, etiquetas)
    RUTA_MODELO.parent.mkdir(exist_ok=True)
    joblib.dump(modelo, RUTA_MODELO)
    print(f"Modelo guardado en {RUTA_MODELO}")

    # Realizar una predicción
    print("Email (120 caracteres, frecuencia 0.85, 7 enlaces):",
          predecir_email(modelo, 120, 0.85, 7))
    print("Email (400 caracteres, frecuencia 0.10, 1 enlace):",
          predecir_email(modelo, 400, 0.10, 1))
