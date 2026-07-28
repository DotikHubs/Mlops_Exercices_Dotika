# Model card - fraud-detector

## Model
- Type: scikit-learn pipeline (StandardScaler + LogisticRegression, class_weight=balanced)
- Version: MLflow registry "fraud-detector", alias @production (v2)
- Owner: your-name - date: 2026-07-06

## Training data
- Source: creditcard.csv (Kaggle ULB) - 284 807 transactions, 492 frauds (0.17%)
- Features: Time, V1-V28 (anonymized PCA components), Amount, plus two derived
  at serving time: amount_log and hour - 32 columns in total
- Split: 80/20 stratified, random_state=42 - scaler fitted on train only

## Metrics (test set)
- PR-AUC global: 0.72
- PR-AUC on amounts over 1000 EUR: not reported - the segment holds a single fraud,
  an average precision computed on it would be meaningless (see limits)
- PR-AUC night segment (first 6 h of each 24 h cycle, relative to dataset start): 0.80
- Threshold 0.99, chosen to minimize business cost (measured optimum 0.991):
  a missed fraud costs its amount, a false alert costs 15 EUR

## Limits
- 2013 data, European cardholders: drift expected elsewhere (monitored in block 7)
- Anonymized features: individual decisions are hard to explain to a customer
- The amounts-over-1000 segment cannot be evaluated: one fraud only in the test
  split - exactly where an error costs most, and exactly where we are blind

## Intended use
- Real-time scoring of card transactions, alerts reviewed by a human analyst
- Out of scope: automatic blocking without human review, creditworthiness scoring

## Contact
- Team fraud-ml: fraud-ml@dotika.example - escalation: see the on-call runbook
