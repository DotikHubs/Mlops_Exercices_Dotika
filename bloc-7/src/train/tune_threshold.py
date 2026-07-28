"""Sweep decision thresholds, keep the one that minimizes business cost."""
import joblib
import numpy as np

from src.train.train import MODELS_DIR, load_data, split

FP_COST = 15.0  # cost of one false alert, in euros


def main():
    X, y = load_data()
    _, X_test, _, y_test = split(X, y)   # only the test half is used here
    # block 2: scaler and model in one — the Pipeline scales then predicts
    # by itself, in the order it was trained
    pipe = joblib.load(MODELS_DIR / "model.joblib")  # block 5: scaler and model in one
    scores = pipe.predict_proba(X_test.to_numpy())[:, 1]

    y_true = y_test.to_numpy()
    amounts = X_test["Amount"].to_numpy()
    # a missed fraud is priced at the average fraud amount in the test set
    # (a simplification — train.py's per-run cost, logged to MLflow, uses
    # each row's own Amount instead), a false alert flat at FP_COST: this
    # is what turns "which threshold is best" into a euro question
    avg_fraud_amount = amounts[y_true == 1].mean()

    def cost(threshold):
        alerts = scores >= threshold
        missed_frauds = int(((y_true == 1) & ~alerts).sum())
        false_alerts = int(((y_true == 0) & alerts).sum())
        return missed_frauds * avg_fraud_amount + false_alerts * FP_COST

    # the fine step and the high upper bound are not decorative: with
    # class_weight="balanced" the model's probabilities are pushed upward,
    # so the cost-minimizing threshold lives close to 0.99 rather than
    # near the naive default of 0.5. A sweep stopping at, say, 0.95 would
    # just return its own upper bound — a sign of looking in the wrong
    # place, not of having found the optimum
    thresholds = np.arange(0.05, 1.00, 0.001)
    costs = [cost(t) for t in thresholds]
    # argmin gives the POSITION of the lowest cost, not the cost itself —
    # that position is what indexes back into `thresholds` for `best`
    best = float(thresholds[int(np.argmin(costs))])
    print(f"cost at threshold 0.50: {cost(0.50):,.0f} EUR")
    print(f"best threshold: {best:.3f} (cost {min(costs):,.0f} EUR)")


if __name__ == "__main__":
    main()
