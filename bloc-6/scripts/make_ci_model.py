"""Build a throwaway fixture model so the API tests can run in CI."""
# models/ is not versioned in git, and the CI runner has no MLflow server to
# ask for one - so the tests need a model built on the spot. We build it
# fresh here rather than committing a trained model.joblib to the repo: a
# binary in git is executable code the reviewer is asked to trust on faith,
# it cannot be diffed, and it would silently drift out of sync with
# src/train/train.py the moment either one changes without the other.
from pathlib import Path

import joblib
import pandas as pd
from sklearn.linear_model import LogisticRegression
from sklearn.pipeline import Pipeline
from sklearn.preprocessing import StandardScaler

from src.train.train import add_features

df = add_features(pd.read_csv("data/sample.csv"))
X, y = df.drop(columns=["Class"]), df["Class"]

model = Pipeline([
    ("scaler", StandardScaler()),
    ("clf", LogisticRegression(class_weight="balanced", max_iter=1000)),
]).fit(X.to_numpy(), y)   # numpy, like the served model - no feature-name mismatch

Path("models").mkdir(exist_ok=True)
joblib.dump(model, "models/model.joblib")
print(f"CI fixture model written: {X.shape[1]} features")
