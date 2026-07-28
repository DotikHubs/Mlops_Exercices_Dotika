import json
import math
from contextlib import asynccontextmanager
from pathlib import Path

import joblib
import numpy as np
from fastapi import FastAPI
from pydantic import BaseModel, Field

# a named constant, not a bare 0.5 sprinkled through the code: the right cutoff is
# whatever you measured on your own cost-per-error sweep in block 2, not the
# textbook default - and class_weight="balanced" pushes this model's scores high
THRESHOLD = 0.99  # replace with the threshold you measured in block 2
MODEL_PATH = Path("models/model.pkl")
SCALER_PATH = Path("models/scaler.pkl")
FEEDBACK_PATH = Path("data/feedback.jsonl")

ml = {}


@asynccontextmanager
async def lifespan(app: FastAPI):
    # everything before yield runs once at startup, everything after runs once at
    # shutdown - this is where the model belongs, never inside predict(), which
    # would re-run this load on every request: 0.24ms/request measured that way
    # against 0.08ms once here (3x, on this 3KB model - 2026-07-20). the gap grows
    # with model size, and it is counted in seconds per request by block 7.
    # load once at startup, not on every request
    ml["model"] = joblib.load(MODEL_PATH)
    ml["scaler"] = joblib.load(SCALER_PATH)
    yield
    ml.clear()  # shutdown: release what startup acquired


app = FastAPI(title="Fraud Detection API", version="0.1.0", lifespan=lifespan)


class Transaction(BaseModel):
    # every field is validated before the model ever sees it: a 422 here costs far
    # less than a prediction computed on nonsense input. time and amount can never
    # be negative; v1..v28 default to 0.0 so a caller can send only the handful of
    # anonymized components that matter and let the rest fall back
    time: float = Field(ge=0)
    amount: float = Field(ge=0)
    v1: float = 0.0
    v2: float = 0.0
    v3: float = 0.0
    v4: float = 0.0
    v5: float = 0.0
    v6: float = 0.0
    v7: float = 0.0
    v8: float = 0.0
    v9: float = 0.0
    v10: float = 0.0
    v11: float = 0.0
    v12: float = 0.0
    v13: float = 0.0
    v14: float = 0.0
    v15: float = 0.0
    v16: float = 0.0
    v17: float = 0.0
    v18: float = 0.0
    v19: float = 0.0
    v20: float = 0.0
    v21: float = 0.0
    v22: float = 0.0
    v23: float = 0.0
    v24: float = 0.0
    v25: float = 0.0
    v26: float = 0.0
    v27: float = 0.0
    v28: float = 0.0


class Feedback(BaseModel):
    transaction_id: str
    fraud_confirmed: bool


def to_row(t: Transaction) -> list:
    # same column order as training: Time, V1..V28, Amount, amount_log, hour
    row = [t.time] + [getattr(t, "v" + str(i)) for i in range(1, 29)] + [t.amount]
    row.append(math.log1p(t.amount))   # amount_log — derived at serving time
    row.append((t.time // 3600) % 24)  # hour — derived at serving time
    return row


def score(rows: np.ndarray) -> np.ndarray:
    x = ml["scaler"].transform(rows)
    return ml["model"].predict_proba(x)[:, 1]


def as_verdict(s: float) -> dict:
    return {"fraud_score": round(float(s), 4),
            "verdict": "ALERT" if s >= THRESHOLD else "OK"}


@app.post("/predict")
def predict(transaction: Transaction):
    s = score(np.array([to_row(transaction)]))[0]
    return as_verdict(s)


@app.post("/batch")
def batch(transactions: list[Transaction]):
    # one round trip for many transactions, cheaper than looping /predict
    # client-side - and Pydantic still validates every item on its own: one bad
    # transaction in the list fails the whole request, nothing slips through
    rows = np.array([to_row(t) for t in transactions])
    return {"results": [as_verdict(s) for s in score(rows)]}


@app.post("/feedback")
def feedback(fb: Feedback):
    # ground truth, appended as it arrives - the record whoever audits or
    # retrains later will compare the model's verdicts against
    FEEDBACK_PATH.parent.mkdir(parents=True, exist_ok=True)
    with FEEDBACK_PATH.open("a", encoding="utf-8") as f:
        f.write(json.dumps(fb.model_dump()) + "\n")
    return {"stored": True}


@app.get("/health")
def health():
    # "I'm alive, the model is loaded" - read by machines, not humans: an
    # orchestrator (kubernetes, from block 7 on) polls this every 10s. be
    # clear-eyed about what it proves though: the lifespan loads the model before
    # the app can answer at all, so if loading failed nothing would be listening -
    # model_loaded is always true whenever you get a reply. it attests a live
    # process, not a sound model.
    return {"status": "ok", "model_loaded": "model" in ml}
