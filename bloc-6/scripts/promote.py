# The low-level registry client: unlike mlflow.log_*, which writes into the
# run that is currently open, this one drives the registry from the outside,
# with no run open at all.
from mlflow import MlflowClient

client = MlflowClient(tracking_uri="http://127.0.0.1:5000")
# The served model designates itself by this alias, not by "the last file
# written" or a hard-coded version number: an alias is a named pointer, moved
# in one line, so a rollback is "repoint the alias" rather than "redeploy".
# Change version= and rerun -> that IS the rollback.
client.set_registered_model_alias("fraud-detector", "production", version=2)
print("alias @production -> version 2")
