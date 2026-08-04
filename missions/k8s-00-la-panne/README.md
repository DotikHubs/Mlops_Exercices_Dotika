# Mission — La panne

**Compte quinze minutes.** Prérequis : le cluster kind du bloc 6 debout, avec le
déploiement stable de `fraud-api` à trois réplicas, son Service, et l'image
`fraud-api` construite au bloc 3.

Il est 15 h. La v13 du détecteur est en canary depuis dix minutes. Le tableau de
bord est vert, aucune alerte n'a tiré, et le client vient d'appeler : **pour lui,
rien n'a changé.**

**Ta mission : comprendre pourquoi, et faire en sorte que le canari serve
vraiment du trafic.**

Personne ne va te donner la démarche. C'est le but : à ce stade tu as tout ce
qu'il faut, il ne te manque que l'habitude de regarder dans le bon ordre.

## Ce qu'il y a dans le dossier

```
canary-v13.yaml    le manifeste qui a été déployé — c'est lui, le patient
check.sh           dit si le canari sert du trafic. Il ne dit pas pourquoi
```

## Préparer, puis lancer

La v13 existe sur ta machine — c'est la même image que la v1, retaguée pour
l'occasion (le code n'est pas le sujet ici) :

```bash
docker tag fraud-api:0.1 fraud-api:0.13
kubectl apply -f canary-v13.yaml
```

À partir de là, tu es seul. Prends deux minutes pour **écrire ce que tu observes
avant de toucher à quoi que ce soit** — ce qu'affiche l'écran, et ce que le
client vit. Ce ne sont pas les mêmes phrases, et l'écart entre les deux est
souvent la panne elle-même.

## C'est fini quand

```bash
./check.sh
```

Trois choses passent au vert :

1. le pod du canari est **Ready**, pas seulement Running ;
2. il apparaît dans les **endpoints** du Service `fraud-api` ;
3. le déploiement stable a toujours ses **trois** réplicas — on ne répare pas en
   cassant à côté.

## Si tu bloques

Demande un indice à voix haute. Il y en a trois, de plus en plus précis, et
**ils se demandent** : personne ne viendra te les donner.

Une seule chose à ne pas faire : supprimer le canari pour « repartir propre ».
Un incident qu'on efface est un incident qu'on ne comprend pas, et il revient.

---

# Mission — The outage

**Allow fifteen minutes.** Prerequisites: the block 6 kind cluster up, with the
stable `fraud-api` deployment at three replicas, its Service, and the `fraud-api`
image built in block 3.

It is 3 p.m. Version 13 of the detector has been running as a canary for ten
minutes. The dashboard is green, no alert has fired, and the customer has just
called: **as far as they can tell, nothing has changed.**

**Your mission: work out why, and get the canary actually serving traffic.**

Nobody is going to hand you the method. That is the point: by now you have
everything you need — what you lack is the habit of looking in the right order.

## What is in the folder

```
canary-v13.yaml    the manifest that was deployed — this is the patient
check.sh           tells you whether the canary serves traffic. Not why
```

## Set up, then launch

Version 13 already exists on your machine — it is the same image as v1, retagged
for the occasion (the code is not the subject here):

```bash
docker tag fraud-api:0.1 fraud-api:0.13
kubectl apply -f canary-v13.yaml
```

From there you are on your own. Take two minutes to **write down what you observe
before touching anything** — what the screen says, and what the customer
experiences. They are not the same sentences, and the gap between them is often
the outage itself.

## Done when

```bash
./check.sh
```

Three things turn green:

1. the canary pod is **Ready**, not merely Running;
2. it shows up in the **endpoints** of the `fraud-api` Service;
3. the stable deployment still has its **three** replicas — you do not repair one
   thing by breaking another.

## If you get stuck

Ask for a hint out loud. There are three, each more precise than the last, and
**you have to ask**: nobody will offer them.

One thing not to do: delete the canary to "start clean". An incident you erase is
an incident you never understood, and it comes back.
