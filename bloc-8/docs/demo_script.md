# 5-minute demo script

## before starting - reset the stage
- grep '^THRESHOLD' src/serve/app.py: read the value in place
- aim at the OTHER value (flip 0.99 / 0.50), never the one already there
- curl localhost:8001/health, then the BEFORE predict: the score must land
  between 0.50 and 0.99, otherwise change transaction now
- pkill -f "port-forward.*8001", reopen, wait for tunnel 8001: 200
- read the pod answering line: model_version must be the canary's

## min 0-1 - the commit
- show the one-line change (git diff)
- git push, live, in front of the audience
- announce what the pipeline is about to do

## min 1-3 - the chain
- GitHub Actions: tests green, image built, pushed to ghcr.io
- terminal: kind load + kubectl set image on the canary
- kubectl get pods -l track=canary: the new pod becomes ready

## min 3-4 - the proof
- curl /health: the API answers from the cluster
- MLflow UI: the production alias and the served version match

## min 4-5 - the dashboard
- Prometheus: request rate and latency moving with live traffic
- one closing sentence: what would trigger a rollback, and how

## fallback plan
- keep a screen recording of one previous green run
- decide who drives and who narrates before starting
