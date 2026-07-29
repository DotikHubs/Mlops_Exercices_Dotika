> Gabarit rédigé à l'étape 21 du bloc 7 — pas un corrigé : le site demande
> d'ouvrir ce fichier et de remplacer chaque question par sa propre réponse,
> après avoir vécu l'incident (ou le drill de rollback des étapes 19-20) sur
> un vrai cluster. Ce dépôt n'en a pas monté : aucune ligne ci-dessous n'a
> été remplacée, pour ne pas inventer un incident qui n'a pas eu lieu. À
> chacun de rejouer le drill sur son propre cluster kind et de compléter
> avec ses propres constats.
>
> Template written at block 7's step 21 — not a model answer: the site
> asks you to open this file and replace each question with your own
> answer, after actually going through the incident (or the rollback
> drill from steps 19-20) on a real cluster. This repository didn't set
> one up: no line below has been filled in, so as not to invent an
> incident that never happened. It's up to each learner to replay the
> drill on their own kind cluster and fill it in with their own
> findings.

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
