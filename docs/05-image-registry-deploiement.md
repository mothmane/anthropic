# 5. Image, registry et déploiement continu

> Séquences 14h45 – 15h15 (image et registry) et 15h30 – 16h00 (déploiement et démo)

## 5.1 Construire l'image sans Dockerfile : Buildpacks

```bash
mvn spring-boot:build-image
docker run --rm -p 8080:8080 catalogue:1.0.0      # optionnel, si Docker est installé
```

Le plugin Spring Boot utilise les **Cloud Native Buildpacks** (Paketo) : il analyse
le projet et produit une image prête pour la production, sans Dockerfile.

| Ce qu'on obtient gratuitement | Avec un Dockerfile, il faudrait… |
|---|---|
| JRE adapté à la version Java du projet | choisir et maintenir l'image de base |
| Utilisateur **non root** | l'ajouter soi-même |
| Jar découpé en **couches** (dépendances, puis code) : un push ne renvoie que ce qui change | l'écrire à la main |
| Réglage mémoire de la JVM selon le conteneur | le calculer |
| **SBOM** (liste des composants embarqués), utile pour les audits de sécurité | un outil en plus |

**Discussion :** quand préférer un Dockerfile ? (besoins système particuliers,
contrôle total de l'image, image de base imposée par l'entreprise)

## 5.2 Nommer et versionner l'image

```
europe-west1-docker.pkg.dev / formation-devops-2026 / catalogue / catalogue-b1 : 3f9c2e1…
└──────── registry ───────┘   └────── projet ─────┘   └ dépôt ┘   └─ image ──┘   └ SHA du commit
```

On tague avec le **SHA du commit**, jamais seulement `latest` : on sait toujours
**quel code exact** tourne en production, et revenir en arrière revient à redéployer
un SHA précédent.

## 5.3 Le workflow CD

[`.github/workflows/cd.yml`](../.github/workflows/cd.yml), déclenché à chaque merge sur `main` :

```
build-test (réutilise ci.yml) ──► publish ──► deploy (environment: production)
                                   │            │
                                   │            ├─ scripts/deploy.sh : gcloud run deploy
                                   │            └─   puis smoke test : /actuator/health doit répondre
                                   ├─ auth GCP via WIF (id-token: write)
                                   ├─ mvn spring-boot:build-image -> image:SHA
                                   └─ docker push -> Artifact Registry
```

À souligner :

- **`needs`** : on ne publie pas une image dont les tests échouent, on ne déploie pas une image non publiée.
- **`concurrency`** : deux merges rapprochés ne déploient jamais en parallèle.
- **`environment: production`** : historique des déploiements dans GitHub. Bonus : ajouter un *required reviewer* sur l'environnement, et le déploiement attend une validation humaine (c'est le cas dans beaucoup d'entreprises).
- **`paths-ignore`** : un changement de doc ne redéploie pas l'appli. Un changement de `scripts/deploy.sh`, lui, redéploie : c'est voulu, ses réglages s'appliquent ainsi.

## 5.4 Atelier

1. Copier `cd.yml` sur une branche, ouvrir la MR, la faire relire, merger.
2. Suivre le run : `build-test` → `publish` → `deploy`.
3. Dans la console GCP : **Artifact Registry** → l'image taguée avec le SHA ; **Cloud Run** → la nouvelle révision.
4. Récupérer l'URL (résumé du run, ou `environment` *production* sur la page du dépôt).

## 5.5 Démo au PO (sprint review)

Chaque binôme rejoue les critères d'acceptation **sur l'URL publique**, avec
[`api.http`](../api.http) ou `curl` :

```bash
URL=https://catalogue-b1-xxxxx.europe-west1.run.app

curl -i -X POST $URL/api/products -H 'Content-Type: application/json' \
     -d '{"name":"Clavier","description":"Mécanique","price":89.90}'
curl -s $URL/api/products
curl -i $URL/api/products/999          # 404 attendu
```

Le PO valide (ou pas) chaque story. **Question piège du PO :** « je peux créer un
produit sans nom, avec un prix négatif ? » Oui… c'est le point de départ de l'itération 2.

## Pièges fréquents

| Symptôme | Cause |
|---|---|
| `Unauthenticated request` au `docker push` | Oubli de `gcloud auth configure-docker <région>-docker.pkg.dev` |
| `Permission "artifactregistry.repositories.uploadArtifacts" denied` | Le nom de l'image ne pointe pas vers le dépôt `catalogue` du socle (faute dans `GCP_REGION` ou `GCP_PROJECT_ID`) |
| Le déploiement réussit mais le smoke test échoue | L'appli n'écoute pas sur `$PORT` : voir `server.port: ${PORT:8080}` dans `application.yml` |
| Les produits disparaissent après un déploiement | Normal : H2 est en mémoire. Point de discussion pour la rétro |
| Premier appel lent (5 à 10 s) | Démarrage à froid (`min_instances = 0`). C'est la story INFRA-1 de l'itération 2 |
