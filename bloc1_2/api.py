"""API FastAPI qui sert le modele de detection de fraude.

Lancer :  python api.py     puis ouvrir http://127.0.0.1:8000/docs
"""

from contextlib import asynccontextmanager
from pathlib import Path

import joblib
import pandas as pd
import uvicorn
from fastapi import FastAPI
from pydantic import BaseModel

MODEL_PATH = Path(__file__).parent / "model.pkl"

model = None  # rempli au demarrage par lifespan()


@asynccontextmanager
async def lifespan(app: FastAPI):
    # Le modele est charge UNE SEULE FOIS, au demarrage de l'API.
    # Le charger dans /predict rechargerait le .pkl a chaque requete (~1s) : beaucoup trop lent.
    # NB : un .pkl peut executer du code a l'ouverture, donc on ne charge que des
    # fichiers de confiance. Ici c'est celui produit par notre propre train.py.
    global model
    model = joblib.load(MODEL_PATH)
    print(f"Modele charge : {len(model.feature_names_in_)} features attendues")
    yield
    # Apres le yield = code execute a l'arret de l'API (rien a nettoyer ici).


app = FastAPI(title="Fraud Detection API", lifespan=lifespan)


class Transaction(BaseModel):
    """Les 30 colonnes du dataset, sans la colonne Class qui est ce qu'on predit."""

    Time: float
    V1: float
    V2: float
    V3: float
    V4: float
    V5: float
    V6: float
    V7: float
    V8: float
    V9: float
    V10: float
    V11: float
    V12: float
    V13: float
    V14: float
    V15: float
    V16: float
    V17: float
    V18: float
    V19: float
    V20: float
    V21: float
    V22: float
    V23: float
    V24: float
    V25: float
    V26: float
    V27: float
    V28: float
    Amount: float

    # Exemple pre-rempli dans /docs : une vraie fraude du dataset.
    # Il suffit de cliquer "Try it out" puis "Execute" pour tester l'API.
    model_config = {
        "json_schema_extra": {
            "examples": [
                {
                    "Time": 406.0, "V1": -2.3122, "V2": 1.952, "V3": -1.6099,
                    "V4": 3.9979, "V5": -0.5222, "V6": -1.4265, "V7": -2.5374,
                    "V8": 1.3917, "V9": -2.7701, "V10": -2.7723, "V11": 3.202,
                    "V12": -2.8999, "V13": -0.5952, "V14": -4.2893, "V15": 0.3897,
                    "V16": -1.1407, "V17": -2.8301, "V18": -0.0168, "V19": 0.417,
                    "V20": 0.1269, "V21": 0.5172, "V22": -0.035, "V23": -0.4652,
                    "V24": 0.3202, "V25": 0.0445, "V26": 0.1778, "V27": 0.2611,
                    "V28": -0.1433, "Amount": 0.0,
                }
            ]
        }
    }


class Prediction(BaseModel):
    fraude: bool
    probabilite_fraude: float


@app.get("/")
def accueil() -> dict:
    """Verifie que l'API tourne et que le modele est bien charge."""
    return {"status": "ok", "modele_charge": model is not None}


@app.get("/features")
def features() -> list[str]:
    """Les colonnes attendues par le modele, dans l'ordre. Utile pour debugger."""
    return list(model.feature_names_in_)


@app.post("/predict")
def predict(transaction: Transaction) -> Prediction:
    """Predit si une transaction est frauduleuse."""
    # Le point qui coince toujours : scikit-learn veut les memes colonnes, dans le
    # MEME ORDRE qu'a l'entrainement. On construit donc un DataFrame d'une seule
    # ligne, puis on reordonne ses colonnes avec model.feature_names_in_
    # (la liste memorisee dans le .pkl) plutot que de s'y fier a la main.
    X = pd.DataFrame([transaction.model_dump()])[model.feature_names_in_]

    classe = int(model.predict(X)[0])
    # predict_proba renvoie [proba_classe_0, proba_classe_1] : on veut la colonne 1 (fraude).
    proba = float(model.predict_proba(X)[0][1])

    return Prediction(fraude=bool(classe), probabilite_fraude=round(proba, 4))


if __name__ == "__main__":
    uvicorn.run(app, host="127.0.0.1", port=8000)
