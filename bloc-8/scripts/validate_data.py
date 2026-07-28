# Checked as a CI job, before training runs: a silently corrupted dataset
# (a renamed column, a shifted schema, a fraud rate that drifted to zero)
# does not fail loudly here - it fails quietly later, as a model that trains
# "successfully" on garbage, passes the gate on a broken measurement, and
# only shows its damage in production. Catching it here, in one script with
# a clear exit code, is far cheaper than tracing it back from a bad verdict.
import sys

import pandas as pd

EXPECTED_COLUMNS = ["Time"] + [f"V{i}" for i in range(1, 29)] + ["Amount", "Class"]


def fail(message):
    print(f"DATA VALIDATION FAILED: {message}")
    sys.exit(1)


def main(path):
    df = pd.read_csv(path)

    if list(df.columns) != EXPECTED_COLUMNS:
        fail(f"schema mismatch, expected 31 known columns, got: {list(df.columns)}")
    for col in EXPECTED_COLUMNS:
        if not pd.api.types.is_numeric_dtype(df[col]):
            fail(f"column {col} is not numeric")
    if df.isna().any().any():
        fail("dataset contains NaN values")
    if (df["Amount"] < 0).any():
        fail("negative Amount found")
    if not df["Class"].isin([0, 1]).all():
        fail("Class must be 0 or 1")
    fraud_rate = df["Class"].mean()
    # Class holds only 0s and 1s, so its mean IS the fraud rate - no counting
    # needed. A rate outside this band usually means the sampling or the
    # source file broke, not that fraud itself changed overnight.
    if not 0.0005 <= fraud_rate <= 0.01:
        fail(f"fraud rate {fraud_rate:.4%} outside [0.05%, 1%]")

    print(f"data OK: {len(df)} rows, fraud rate {fraud_rate:.4%}")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "data/sample.csv")
