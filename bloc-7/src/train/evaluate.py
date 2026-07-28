"""Final judgment: confusion matrix, PR curve, priciest missed frauds."""
from pathlib import Path

import joblib
import matplotlib.pyplot as plt
from sklearn.metrics import (
    average_precision_score,
    confusion_matrix,
    precision_recall_curve,
)

from src.train.train import MODELS_DIR, load_data, split

plt.switch_backend("Agg")  # headless backend, set after the imports (ruff E402 safe)

THRESHOLD = 0.99  # the threshold you kept at step 11
REPORTS_DIR = Path("reports")


def main():
    REPORTS_DIR.mkdir(exist_ok=True)
    X, y = load_data()
    _, X_test, _, y_test = split(X, y)   # only the test half is used here
    # block 2: scaler and model in one — no more separate .pkl files, and
    # no separate scaler.transform() to remember below: the Pipeline
    # applies scaling then the model itself, in the order it was trained
    pipe = joblib.load(MODELS_DIR / "model.joblib")  # block 5: scaler and model in one
    scores = pipe.predict_proba(X_test.to_numpy())[:, 1]

    # 1. confusion matrix at the chosen threshold
    preds = (scores >= THRESHOLD).astype(int)
    # .ravel() flattens the 2x2 table into four numbers, in this exact
    # order: TN, FP, FN, TP. Swap the order and you read the model
    # backwards — a false negative here is a fraud that got through
    tn, fp, fn, tp = confusion_matrix(y_test, preds).ravel()
    print(f"TN={tn}  FP={fp}  FN={fn}  TP={tp}")

    # 2. precision-recall curve, saved as an image
    # precision_recall_curve returns precision/recall for every possible
    # threshold, not just THRESHOLD above — the full portrait, used here
    # only to draw the curve and recompute the same PR-AUC as train.py
    precision, recall, _ = precision_recall_curve(y_test, scores)
    pr_auc = average_precision_score(y_test, scores)
    plt.figure(figsize=(7, 5))
    plt.plot(recall, precision, color="#E6332A")
    plt.xlabel("recall")
    plt.ylabel("precision")
    plt.title(f"PR curve - AP = {pr_auc:.3f}")
    plt.grid(True, alpha=0.3)
    plt.savefig(REPORTS_DIR / "pr_curve.png", dpi=150)
    print("saved: reports/pr_curve.png")

    # 3. the ten priciest missed frauds
    # a false negative here is a fraud that slipped through: the amount is
    # simply lost, which is why looking at the priciest misses first (not
    # a random sample of them) is where the business cost actually hides
    test = X_test.copy()
    test["true_class"] = y_test.to_numpy()
    test["score"] = scores
    missed = test[(test["true_class"] == 1) & (test["score"] < THRESHOLD)]
    top10 = missed.sort_values("Amount", ascending=False).head(10)
    print(top10[["Time", "Amount", "score"]].to_string())


if __name__ == "__main__":
    main()
