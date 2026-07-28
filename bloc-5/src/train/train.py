"""Fraud detection baseline: logistic regression, honestly evaluated."""
import argparse
from pathlib import Path

import joblib
import matplotlib.pyplot as plt
import mlflow
import mlflow.sklearn
import numpy as np
import pandas as pd
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import average_precision_score, precision_recall_curve
from sklearn.model_selection import train_test_split
from sklearn.pipeline import Pipeline
from sklearn.preprocessing import StandardScaler

plt.switch_backend("Agg")  # headless backend, set after the imports (ruff E402 safe)

DATA_PATH = Path("data/creditcard.csv")
MODELS_DIR = Path("models")
REPORTS_DIR = Path("reports")
RANDOM_STATE = 42


def add_features(df):          # unchanged since block 2 — the feature contract
    df = df.copy()
    df["amount_log"] = np.log1p(df["Amount"])
    df["hour"] = (df["Time"] // 3600) % 24
    return df


def load_data(path=DATA_PATH):  # kept: evaluate.py and tune_threshold.py import it
    df = add_features(pd.read_csv(path))
    return df.drop(columns=["Class"]), df["Class"]


def split(X, y):
    return train_test_split(
        X, y, test_size=0.2, stratify=y, random_state=RANDOM_STATE
    )


def main(c, class_weight, threshold):
    X, y = load_data()
    X_tr, X_te, y_tr, y_te = split(X, y)

    # argparse only ever hands us strings; "none" is how the CLI spells
    # "no class_weight", since there is no way to pass Python's None in
    cw = None if class_weight == "none" else class_weight
    # block 2 shipped the scaler and the model as two separate .pkl files
    # that had to stay in sync by hand. A Pipeline fuses them into one
    # object: fit() scales then fits, predict_proba() scales then
    # predicts, always in that order — forgetting to scale at serving
    # time (block 2's costliest mistake) stops being possible
    model = Pipeline([
        ("scaler", StandardScaler()),
        ("clf", LogisticRegression(C=c, class_weight=cw, max_iter=1000)),
    ])

    mlflow.set_tracking_uri("http://127.0.0.1:5000")
    mlflow.set_experiment("fraud-detector")
    # a run is one page of the lab notebook: everything logged inside this
    # `with` block attaches to it, and it closes itself on exit — no more
    # copy-pasting numbers into a markdown table by hand
    with mlflow.start_run():
        # params are the input settings, fixed once per run; metrics
        # (below) are what gets measured. The distinction is not
        # cosmetic — MLflow's UI only sorts and compares runs on metrics
        mlflow.log_params({"C": c, "class_weight": class_weight,
                           "threshold": threshold,
                           "features": "time_v1_v28_amount_amountlog_hour"})

        model.fit(X_tr.to_numpy(), y_tr)  # plain arrays: training speaks the
        proba = model.predict_proba(X_te.to_numpy())[:, 1]  # same language as serving
        pred = (proba >= threshold).astype(int)

        pr_auc = average_precision_score(y_te, proba)
        missed = (y_te == 1) & (pred == 0)
        false_alert = (y_te == 0) & (pred == 1)
        # unlike block 2's tune_threshold (which priced every missed
        # fraud at the test set's average fraud amount), each missed
        # fraud is now priced at its own real Amount — a false alert
        # still costs a flat 15 EUR to review
        cost = X_te.loc[missed, "Amount"].sum() + 15 * false_alert.sum()
        mlflow.log_metrics({"pr_auc": pr_auc, "cost_eur": float(cost)})

        REPORTS_DIR.mkdir(exist_ok=True)
        prec, rec, _ = precision_recall_curve(y_te, proba)
        plt.plot(rec, prec)
        plt.xlabel("recall")
        plt.ylabel("precision")
        plt.savefig(REPORTS_DIR / "pr_curve.png")
        # log_artifact uploads a file that must already exist on disk —
        # hence the savefig() right above, before this call, not after
        mlflow.log_artifact(str(REPORTS_DIR / "pr_curve.png"))

        y_true = y_te.to_numpy()
        # segments are fixed before looking at any result, and are the
        # same for every model compared: a global PR-AUC can hide a model
        # that quietly fails on exactly the transactions that cost the
        # most (see "night" below, the segment analyzed further down)
        segments = {
            "large_amounts": (X_te["Amount"] > 1000).to_numpy(),
            "night": ((X_te["Time"] % 86400) < 6 * 3600).to_numpy(),
        }
        MIN_FRAUDS = 10   # below this, an average precision means nothing
        for name, mask in segments.items():
            # testing for "at least one fraud" is not enough: on this
            # dataset the large_amounts segment holds exactly one fraud,
            # so its average precision would read a mechanical 1.0 the
            # moment that single row ranks well — an empty number, not a
            # real performance. Below MIN_FRAUDS we skip the segment and
            # say nothing about it, rather than report a number that lies
            if y_true[mask].sum() >= MIN_FRAUDS:
                seg_auc = average_precision_score(y_true[mask], proba[mask])
                mlflow.log_metric(f"pr_auc_{name}", seg_auc)
                print(f"pr_auc_{name}={seg_auc:.4f}  ({int(mask.sum())} tx)")

        # the frauds we missed, priciest first - the matter of the analysis
        missed_rows = X_te[(y_true == 1) & (pred == 0)].copy()
        missed_rows["score"] = proba[(y_true == 1) & (pred == 0)]
        worst = missed_rows.sort_values("Amount", ascending=False).head(20)
        worst[["Time", "Amount", "score"]].to_csv(
            REPORTS_DIR / "worst_errors.csv", index=False)
        mlflow.log_artifact(str(REPORTS_DIR / "worst_errors.csv"))

        # logs the WHOLE pipeline (scaler + classifier) under the name
        # "model" — this is the object the registry will later serve to
        # the API; logging the bare classifier alone is the classic
        # mistake, since it would reach production with no scaling at all
        mlflow.sklearn.log_model(model, artifact_path="model")
        MODELS_DIR.mkdir(exist_ok=True)
        joblib.dump(model, MODELS_DIR / "model.joblib")  # the API's local fallback
        print(f"pr_auc={pr_auc:.4f}  cost_eur={cost:.0f}")


if __name__ == "__main__":
    p = argparse.ArgumentParser()
    p.add_argument("--c", type=float, default=1.0)
    p.add_argument("--class-weight", default="balanced")
    p.add_argument("--threshold", type=float, default=0.5)
    a = p.parse_args()
    main(a.c, a.class_weight, a.threshold)
