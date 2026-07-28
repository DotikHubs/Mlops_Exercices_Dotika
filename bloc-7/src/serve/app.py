import json
import math
import os
from contextlib import asynccontextmanager
from pathlib import Path

import joblib
import mlflow
import mlflow.sklearn
import numpy as np
from fastapi import FastAPI
from prometheus_client import Counter
from prometheus_fastapi_instrumentator import Instrumentator
from pydantic import BaseModel, Field

# a named constant, not a bare 0.5 sprinkled through the code: the right cutoff is
# whatever you measured on your own cost-per-error sweep in block 2, not the
# textbook default - and class_weight="balanced" pushes this model's scores high
THRESHOLD = 0.99  # replace with the threshold you measured in block 2
FEEDBACK_PATH = Path("data/feedback.jsonl")

# bound the registry call: MLflow reads these at request time, so placing them
# after the imports works - and keeps every import at the top of the file
# without them, an unreachable registry can take over 100s to give up, and the
# fallback below would only fire after that - block 7's startup probe grants just
# 120s of grace, so a slow registry alone could tip the pod into CrashLoopBackOff
os.environ.setdefault("MLFLOW_HTTP_REQUEST_MAX_RETRIES", "1")
os.environ.setdefault("MLFLOW_HTTP_REQUEST_TIMEOUT", "3")

PIPELINE_PATH = Path("models/model.joblib")  # written by src/train/train.py

ml = {}


@asynccontextmanager
async def lifespan(app: FastAPI):
    mlflow.set_tracking_uri(
        os.getenv("MLFLOW_TRACKING_URI", "http://127.0.0.1:5000"))
    # preferred: ask the registry which version is "production" right now, so
    # moving the alias serves a different model to the next pod that starts, with
    # no code change and a traced, written justification behind the switch
    try:
        # the registry serves a Pipeline: scaler + model in one object
        ml["model"] = mlflow.sklearn.load_model(
            "models:/fraud-detector@production")
        # which version is behind the alias, right now? /health must say it
        ml["version"] = mlflow.MlflowClient().get_model_version_by_alias(
            "fraud-detector", "production").version
        ml["source"] = "registry"
    except Exception as exc:  # noqa: BLE001 - a fallback must catch everything
        # the safety net: registry unreachable, keep serving instead of refusing
        # to start - a production API staying up on a slightly stale model beats
        # an API that is down; one retraining regenerates this file when ready
        print(f"registry unavailable ({exc}), falling back to joblib")
        ml["model"] = joblib.load(PIPELINE_PATH)  # the very same Pipeline
        ml["version"] = "local-joblib"
        ml["source"] = "local"
    ml["scaler"] = None  # either way, the Pipeline scales by itself
    yield
    ml.clear()


app = FastAPI(title="Fraud Detection API", version="0.1.0", lifespan=lifespan)

# infra metrics for free: throughput, latency, HTTP status codes - one line, and
# it never touches the routes below. this is the machine's health, not the
# model's: a 200 OK says nothing about whether the verdict was right.
Instrumentator().instrument(app).expose(app)

# the instrumentator above only sees HTTP - it can't tell a verdict from a coin
# flip. this counter can: one series per verdict value, on the same /metrics
# a business metric - count verdicts by type
VERDICTS = Counter("fraud_verdicts_total", "Model verdicts served", ["verdict"])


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
    # registry or local, it is the same Pipeline: it scales by itself
    return ml["model"].predict_proba(rows)[:, 1]


def as_verdict(s: float) -> dict:
    verdict = "ALERT" if s >= THRESHOLD else "OK"
    # a Prometheus series is born when first incremented, not when declared above
    # - /metrics won't show fraud_verdicts_total until the first prediction is served
    VERDICTS.labels(verdict=verdict).inc()
    return {"fraud_score": round(float(s), 4), "verdict": verdict}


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
    # unlike block 3, "alive" is no longer the whole story: model_source and
    # model_version say which model actually answers /predict right now -
    # registry or local fallback, and which version. block 8 checks this number
    # against the registry.
    return {"status": "ok", "model_loaded": "model" in ml,
            "model_source": ml["source"], "model_version": ml["version"]}
