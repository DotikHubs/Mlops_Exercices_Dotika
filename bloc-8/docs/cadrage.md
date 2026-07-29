> Exemple de cadrage rédigé à l'étape 6 du bloc 1 — pas un corrigé : chaque
> apprenant écrit le sien, avec ses propres mots.
>
> Example scoping written at block 1's step 6 — not a model answer: each
> learner writes their own, in their own words.

# Scoping - real-time card fraud detection

## Objective
Score every card transaction in near real time and block likely frauds
before they complete, without hurting honest customers.

## Data
- Kaggle: mlg-ulb/creditcardfraud
- 284,807 real transactions over 2 days, 492 frauds (0.173%)
- The 20% test split is untouchable: never fitted on, never rebalanced

## Metrics
- Model quality: PR-AUC (average_precision_score), target 0.70 or above
- Decision metric: business cost, to minimize
  cost = missed_frauds x avg_fraud_amount + false_alerts x 15 EUR
- Accuracy is banned: "always legit" scores 99.83% and catches nothing

## Constraints
- Latency: under 300 ms per decision
- Reproducibility: random_state=42 everywhere, data and models out of Git
