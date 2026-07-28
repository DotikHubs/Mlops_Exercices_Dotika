import joblib
import pandas as pd
from fastapi.testclient import TestClient

from src.serve.app import app
from src.train.train import add_features

VALID = {"time": 3600, "amount": 129.90, "v14": -8.31, "v12": -5.20}
# countermeasure 3 must NOT use VALID: it scores 0.9999999... , and the
# sigmoid there is so flat that dropping log1p still rounds to 1.0.
# BORDERLINE sits mid-range, where a wrong feature moves the score visibly.
BORDERLINE = {"time": 3600, "amount": 78.50, "v14": -1.70, "v12": -1.10}


def test_health():
    with TestClient(app) as client:
        # the "with" is what triggers the lifespan, hence the model load: without
        # it, ml["model"] stays empty and every test below fails on a KeyError
        r = client.get("/health")
        assert r.status_code == 200
        assert r.json() == {"status": "ok", "model_loaded": True}


def test_predict_valid():
    with TestClient(app) as client:
        r = client.post("/predict", json=VALID)
        assert r.status_code == 200
        body = r.json()
        assert 0.0 <= body["fraud_score"] <= 1.0
        assert body["verdict"] in ("ALERT", "OK")


def test_predict_negative_amount_is_rejected():
    with TestClient(app) as client:
        # Field(ge=0) turns this away with a 422 before it ever reaches the model
        # - not a 500, which would mean we are the ones who broke something
        r = client.post("/predict", json={"time": 3600, "amount": -50.00})
        assert r.status_code == 422


def test_batch_returns_one_verdict_per_transaction():
    with TestClient(app) as client:
        payload = [VALID, {"time": 7200, "amount": 12.50}]
        r = client.post("/batch", json=payload)
        assert r.status_code == 200
        assert len(r.json()["results"]) == 2


def test_no_skew_between_training_and_serving():
    # countermeasure 3: one raw transaction, scored by the API and by the
    # training pipeline. The two scores must be the same one.
    # amount_log and hour are recomputed by to_row() rather than imported from
    # training - this is the only test that would catch that copy drifting
    raw = pd.DataFrame([{"Time": BORDERLINE["time"],
                         **{f"V{i}": BORDERLINE.get(f"v{i}", 0.0) for i in range(1, 29)},
                         "Amount": BORDERLINE["amount"]}])
    model = joblib.load("models/model.pkl")
    scaler = joblib.load("models/scaler.pkl")
    expected = model.predict_proba(scaler.transform(add_features(raw).to_numpy()))[0, 1]

    with TestClient(app) as client:
        served = client.post("/predict", json=BORDERLINE).json()["fraud_score"]

    assert abs(served - float(expected)) < 1e-4
