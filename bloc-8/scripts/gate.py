# A human review of every retrain does not scale, and it is inconsistent from
# one reviewer to the next; this gate makes the same call every time, in CI,
# before anything reaches the registry. It retrains the challenger from the
# committed sample and compares it to the champion - the model currently in
# production, recorded in metrics/baseline.json - and blocks on regression.
import json
import sys

import pandas as pd
from sklearn.linear_model import LogisticRegression
from sklearn.model_selection import StratifiedKFold, cross_val_score
from sklearn.pipeline import Pipeline
from sklearn.preprocessing import StandardScaler

from src.train.train import add_features  # the production feature contract

# ε is a tolerance for training noise, not a discount on quality: it absorbs
# the jump you get when the sample or the training code changes, nothing more
# (with a fixed seed and a committed sample, two runs already agree to the
# ten-thousandth). Never lower it to let a regressing challenger through -
# that defeats the reason this gate exists. Measure your own dispersion
# before trusting 0.02 as anything more than a starting value.
EPSILON = 0.02
BASELINE_PATH = "metrics/baseline.json"


def main():
    df = add_features(pd.read_csv("data/sample.csv"))
    X = df.drop(columns=["Class"])
    y = df["Class"]

    model = Pipeline([
        ("scaler", StandardScaler()),
        ("clf", LogisticRegression(class_weight="balanced", max_iter=1000)),
    ])
    # Cross-validation, not a single train/test split: on a ~0.17%-fraud
    # sample, one split would leave only a handful of frauds in the test set
    # and the PR-AUC would stop meaning anything. The 5 folds make every
    # fraud in the sample count once as a test example.
    cv = StratifiedKFold(n_splits=5, shuffle=True, random_state=42)
    pr_auc = cross_val_score(
        model, X, y, cv=cv, scoring="average_precision").mean()

    with open(BASELINE_PATH) as f:
        baseline = json.load(f)["pr_auc"]

    print(f"challenger pr_auc={pr_auc:.4f}  baseline={baseline:.4f}  epsilon={EPSILON}")
    # NOT (>=) rather than (<): a NaN fails every comparison, so `nan < x` is
    # False and would let a broken training run through as GATE PASSED
    if not (pr_auc >= baseline - EPSILON):
        print("GATE FAILED: model regresses beyond tolerance (or PR-AUC is NaN)")
        sys.exit(1)
    print("GATE PASSED")


if __name__ == "__main__":
    main()
