# usage: python scripts/register.py RUN_ID  (a Run ID pasted from the MLflow UI)
import sys

import mlflow

mlflow.set_tracking_uri("http://127.0.0.1:5000")
# Promotes a run's artifact into a registry entry: the run stays an experiment,
# the registry entry becomes a deployment candidate. Reusing the same model
# name overwrites nothing - MLflow stacks a new version on every call, which
# is why running this script twice (once per run) yields v1 and then v2.
result = mlflow.register_model(f"runs:/{sys.argv[1]}/model", "fraud-detector")
print(f"registered: version {result.version}")
