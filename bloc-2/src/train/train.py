"""Fraud detection baseline: logistic regression, honestly evaluated."""
from pathlib import Path

import joblib
import numpy as np
import pandas as pd
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import average_precision_score
from sklearn.model_selection import train_test_split
from sklearn.preprocessing import StandardScaler

DATA_PATH = Path("data/creditcard.csv")
MODELS_DIR = Path("models")
# freezes every random draw below (the split, the solver's internals): two
# runs of this file give the exact same numbers, which is what makes it
# meaningful to compare "before" and "after" a change
RANDOM_STATE = 42


def add_features(df):
    df = df.copy()
    # log1p tames the skew in Amount: a linear model sees a chasm between
    # 5 EUR and 2000 EUR, a readable slope in log space. The +1 is not
    # decorative either — amounts of exactly 0 exist, and log(0) is -inf
    df["amount_log"] = np.log1p(df["Amount"])
    # Time counts seconds elapsed since the dataset's first row, not
    # wall-clock time (the origin hour is undocumented). // 3600 turns
    # elapsed seconds into elapsed hours; % 24 folds any of them onto a
    # 0-23 dial, so hour 27 becomes 3 again. Fraud rate does cycle with
    # this "hour", even without knowing which hour of the night it is
    df["hour"] = (df["Time"] // 3600) % 24
    return df


def load_data(path=DATA_PATH):
    df = pd.read_csv(path)
    df = add_features(df)
    X = df.drop(columns=["Class"])
    y = df["Class"]
    return X, y


def split(X, y):
    return train_test_split(
        # stratify=y keeps the same ~0.17% fraud ratio in both train and
        # test. Without it, at this rarity, the test set could draw too
        # few frauds and the score would measure luck, not the model
        X, y, test_size=0.2, stratify=y, random_state=RANDOM_STATE
    )


def train(X_train, y_train):
    scaler = StandardScaler()
    X_train_scaled = scaler.fit_transform(X_train.to_numpy())  # fit on train ONLY
    # fitting (or even just looking at) the test set here leaks its
    # statistics into training. The tell is a PR-AUC around 0.99 instead
    # of the ~0.72 an honest split gets on this data — too good is a bug,
    # not a win
    model = LogisticRegression(class_weight="balanced", max_iter=1000)
    # class_weight="balanced" makes each fraud count far more than each
    # legitimate row during training. Without it, at 0.17% fraud, always
    # predicting "legit" already scores over 99.8% accuracy — the model
    # has nothing to gain by learning the fraud pattern at all
    model.fit(X_train_scaled, y_train)
    return model, scaler


def evaluate(model, scaler, X_test, y_test):
    X_test_scaled = scaler.transform(X_test.to_numpy())  # transform, never fit
    scores = model.predict_proba(X_test_scaled)[:, 1]
    # average_precision_score is the PR-AUC: it judges every threshold at
    # once, and stays honest at 0.17% fraud. Accuracy or ROC-AUC would
    # both flatter this model — ROC-AUC gets drowned under ~284k true
    # negatives and looks good even when the model is barely useful
    return average_precision_score(y_test, scores)


def main():
    X, y = load_data()
    X_train, X_test, y_train, y_test = split(X, y)
    model, scaler = train(X_train, y_train)
    pr_auc = evaluate(model, scaler, X_test, y_test)
    MODELS_DIR.mkdir(exist_ok=True)
    joblib.dump(model, MODELS_DIR / "model.pkl")
    joblib.dump(scaler, MODELS_DIR / "scaler.pkl")
    print(f"PR-AUC (test): {pr_auc:.4f}")
    print("saved: models/model.pkl + models/scaler.pkl")


if __name__ == "__main__":
    main()
