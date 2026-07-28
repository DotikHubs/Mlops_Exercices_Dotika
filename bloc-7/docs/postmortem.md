> Gabarit rédigé à l'étape 21 du bloc 7 — pas un corrigé : le site demande
> d'ouvrir ce fichier et de remplacer chaque question par sa propre réponse,
> après avoir vécu l'incident (ou le drill de rollback des étapes 19-20) sur
> un vrai cluster. Ce dépôt n'en a pas monté : aucune ligne ci-dessous n'a
> été remplacée, pour ne pas inventer un incident qui n'a pas eu lieu. À
> chacun de rejouer le drill sur son propre cluster kind et de compléter
> avec ses propres constats.

# Post-mortem - fraud-api v0.3

## Incident
What, when, for how long, and who was affected by it.

## Detection
How we found out: an alert, a metric, drift, or a human looking?
How long between the start and the detection?

## Diagnosis
What we believed, what we checked, what turned out to be true.
Culprit: the code (image) or the model (@production alias)?

## Fix
The move actually played: kubectl rollout undo and/or the alias repointed.
How long between detection and back to normal?

## What we change
Two or three concrete actions, each with an owner.
Not "be more careful": a probe, a test, a threshold.
