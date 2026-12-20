# 4. Le socle GCP et le déploiement en shell

> Séquence 14h15 – 14h45

## 4.0 Un choix assumé : du shell plutôt que Terraform

En entreprise, l'infrastructure se décrit avec un outil d'**Infrastructure as Code**
(Terraform, Pulumi…) : état versionné, `plan` relu en Merge Request, `apply` au merge.

Pour cette journée, on a choisi **deux scripts shell `gcloud`**, pour le besoin de la
démo et pour le temps disponible :

| | Script shell (aujourd'hui) | Terraform (en entreprise) |
|---|---|---|
| Prise en main | Lisible tout de suite, rien à installer de plus | Un langage, un state, un backend à expliquer |
| Ce que ça décrit | Des **commandes** à lancer, dans l'ordre | Un **état** souhaité, que l'outil atteint |
| Voir l'impact avant | Non : on lit le script | Oui : `terraform plan` |
| Supprimer proprement | À la main | `terraform destroy` |

Ce qu'on garde de l'esprit IaC : **les scripts et les réglages sont dans Git**, et un
changement de réglage passe par une Merge Request, comme le code.

## 4.1 Deux scripts, deux propriétaires

```
scripts/
├── gcp-setup.sh   ← SOCLE : équipe plateforme (le formateur), lancé une fois avant la journée
│                    APIs, Artifact Registry, comptes de service, Workload Identity Federation
└── deploy.sh      ← DÉPLOIEMENT : l'équipe (le binôme), lancé par le pipeline CD
                     Crée ou met à jour le service Cloud Run catalogue-bX, puis smoke test
```

Pourquoi le socle est-il à part ? **Le problème de l'œuf et de la poule** : le pipeline
a besoin de WIF et d'un compte de service pour s'authentifier… qui doivent donc exister
*avant* le pipeline. En entreprise, ce socle appartient à l'équipe plateforme.

### Le socle (formateur)

```bash
gcloud auth login
GCP_REGION=europe-west1 scripts/gcp-setup.sh mon-projet-formation \
  mon-org/catalogue-b1 mon-org/catalogue-b2 mon-org/catalogue-b3
```

Le script peut être relancé sans risque : ce qui existe est conservé. Pour ajouter un
dépôt, on le relance avec la liste **complète**. Il affiche à la fin les variables à
créer dans chaque dépôt GitHub.

| Ce qu'il crée | Pourquoi |
|---|---|
| Dépôt Artifact Registry `catalogue` | Le registry Docker privé des images |
| Compte `github-deployer` | L'identité du pipeline, avec des droits **au plus juste** |
| Compte `catalogue-runtime` | L'identité de l'appli sur Cloud Run, **sans aucun droit** |
| Pool et provider WIF | GitHub → GCP **sans clé JSON** (voir ci-dessous) |

### Workload Identity Federation en une image

```
GitHub Actions                                   Google Cloud
──────────────                                   ────────────
1. "Je suis le run 42 du dépôt org/catalogue-b1"
   (jeton OIDC signé par GitHub) ───────────────► 2. Le pool WIF vérifie la signature
                                                     et la condition : dépôt autorisé ?
3. Jeton GCP valable 1 h       ◄───────────────── 4. ...et délivre un jeton court
   du compte github-deployer                         du compte de service
```

Aucun secret ne traîne dans GitHub : rien à faire fuiter, rien à faire tourner.

## 4.2 Le script de déploiement (binômes)

Lire ensemble [`scripts/deploy.sh`](../scripts/deploy.sh). Trois points clés :

**1. Une seule commande crée ou met à jour.** `gcloud run deploy` crée le service au
premier appel, puis déploie une nouvelle révision à chaque appel suivant. Pas d'ordre à
respecter entre « créer l'infra » et « déployer ».

**2. Les réglages sont en tête du script, donc dans Git.**

```bash
MIN_INSTANCES=0      # 0 = scale to zero : pas de coût au repos, démarrage à froid possible
MAX_INSTANCES=2      # plafond : protège la facture
MEMORY=512Mi
CPU=1
```

Les changer, c'est une Merge Request relue, comme le code. C'est ce qu'on fera dans
l'itération 2.

**3. Le script vérifie son propre travail.** Il appelle `/actuator/health` jusqu'à
6 fois, et échoue si l'appli ne répond pas : un déploiement cassé rend le pipeline rouge.

## 4.3 Atelier

1. Copier `scripts/deploy.sh` depuis le dépôt de référence, sur une branche `feature/deploiement`.
2. Le lire en binôme et répondre : que se passe-t-il au premier appel ? au deuxième ? que coûte le service la nuit ?
3. Bonus, si `gcloud` est installé et authentifié : déployer à la main une image de démo.
   ```bash
   GCP_PROJECT_ID=… GCP_REGION=europe-west1 BINOME=b1 GCP_RUNTIME_SA=… \
     scripts/deploy.sh us-docker.pkg.dev/cloudrun/container/hello
   ```
   Le smoke test échoue (l'image *hello* n'a pas `/actuator/health`) : c'est voulu, le script fait son travail.
4. Ouvrir la Merge Request. Elle sera mergée avec le CD, à la séquence suivante.

## Point de discussion

« Pourquoi Terraform en entreprise, si un script suffit ? » Pistes : voir l'impact
**avant** d'appliquer (`plan`), détecter qu'on a modifié la console à la main (dérive),
supprimer proprement, gérer des dizaines de ressources liées entre elles.

## Pièges fréquents

| Symptôme | Cause |
|---|---|
| `Permission 'iam.serviceAccounts.getAccessToken' denied` | Dépôt absent de la liste passée à `gcp-setup.sh`, ou faute de frappe dans `owner/repo` |
| `allUsers` refusé (`FAILED_PRECONDITION`) | Politique d'organisation *Domain restricted sharing* : voir la checklist du [planning](00-planning-journee.md) |
| `variable GCP_RUNTIME_SA manquante` | Variable GitHub non créée dans le dépôt |
| Le smoke test échoue après un déploiement réussi | L'appli n'écoute pas sur `$PORT` : voir `server.port: ${PORT:8080}` dans `application.yml` |
