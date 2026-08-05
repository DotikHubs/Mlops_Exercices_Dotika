"""Entraine le modele de detection de fraude et le sauvegarde dans model.pkl.

Lancer :  python train.py     (venv active, voir README section 2)
"""

from pathlib import Path

import joblib
import pandas as pd
from sklearn.ensemble import RandomForestClassifier
from sklearn.metrics import classification_report
from sklearn.model_selection import train_test_split

DOSSIER = Path(__file__).parent
DATA_PATH = DOSSIER / "data" / "creditcard.csv"
MODEL_PATH = DOSSIER / "model.pkl"

CIBLE = "Class"  # 0 = transaction normale, 1 = fraude


def main() -> None:
    df = pd.read_csv(DATA_PATH)
    X = df.drop(columns=[CIBLE])  # les 30 features
    y = df[CIBLE]

    print(f"{len(df)} transactions, dont {y.sum()} fraudes ({y.mean():.3%})")

    X_train, X_test, y_train, y_test = train_test_split(
        X, y, test_size=0.2, stratify=y, random_state=42
    )

    model = RandomForestClassifier(
        n_estimators=100,
        class_weight="balanced",  # le dataset est tres desequilibre : 0.17% de fraudes
        n_jobs=-1,
        random_state=42,
    )

    # IMPORTANT : on entraine sur un DataFrame (pas sur un array numpy).
    # scikit-learn memorise alors le nom et l'ordre des colonnes dans
    # model.feature_names_in_, et cette info part dans le .pkl.
    # C'est ce qui permettra a l'API de reconstruire l'entree sans se tromper.
    model.fit(X_train, y_train)

    print("\n=== Evaluation sur le jeu de test (20%) ===")
    print(classification_report(y_test, model.predict(X_test), target_names=["normale", "fraude"]))

    joblib.dump(model, MODEL_PATH, compress=3)
    print(f"Modele sauvegarde : {MODEL_PATH.name} ({MODEL_PATH.stat().st_size / 1e6:.1f} Mo)")
    print(f"Features attendues ({len(model.feature_names_in_)}) : {list(model.feature_names_in_)}")


if __name__ == "__main__":
    main()
