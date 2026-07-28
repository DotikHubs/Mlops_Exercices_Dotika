"""Compare recent prediction scores against a reference distribution (KS test)."""
# Drift is the world quietly no longer looking like what the model was
# trained on. We watch the model's OUTPUTS (its fraud scores) rather than its
# inputs: scoring every incoming feature against training would need one
# comparison per column and a threshold for each, while the scores already
# summarize what the model thinks of the world in a single number - if that
# distribution shifts, something the model depends on has changed, whatever
# the cause.
import json
import sys
from pathlib import Path

import numpy as np
from scipy import stats

REFERENCE = Path("data/reference_scores.json")
RECENT = Path("data/recent_scores.json")
P_THRESHOLD = 0.05


def load_scores(path):
    if not path.exists():
        print(f"missing file: {path}")
        sys.exit(2)
    return np.array(json.loads(path.read_text()))


def main():
    ref = load_scores(REFERENCE)
    recent = load_scores(RECENT)
    # Kolmogorov-Smirnov: a two-sample test that compares the reference and
    # recent score distributions and returns how likely it is that both were
    # drawn from the same distribution (the p-value below).
    ks_stat, p_value = stats.ks_2samp(ref, recent)
    print(f"reference: n={len(ref)}  mean={ref.mean():.3f}  q95={np.quantile(ref, 0.95):.3f}")
    print(f"recent:    n={len(recent)}  mean={recent.mean():.3f}  q95={np.quantile(recent, 0.95):.3f}")
    print(f"KS statistic={ks_stat:.3f}  p-value={p_value:.4f}")
    if p_value < P_THRESHOLD:
        print("ALERT: score distribution has drifted")
        return 1
    print("OK: no significant drift detected")
    return 0


if __name__ == "__main__":
    sys.exit(main())
