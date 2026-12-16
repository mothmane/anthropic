# 3. Intégration continue et Merge Request

> Séquence 13h30 – 14h15

## 3.1 Pourquoi

En entreprise, **personne ne pousse directement sur `main`**. Tout passe par une
Merge Request (GitLab) ou Pull Request (GitHub, même concept) :

```
feature/xxx ──push──► MR ──► CI verte ? ──► revue OK ? ──► merge sur main ──► CD
```

## 3.2 Le workflow CI

Copier [`.github/workflows/ci.yml`](../.github/workflows/ci.yml) depuis le dépôt de référence et le lire ensemble :

| Élément | Rôle |
|---|---|
| `on: pull_request` | Se déclenche à chaque MR vers `main`, et à chaque nouveau push sur la MR |
| `on: workflow_call` | Le CD réutilise ce même workflow : « build + tests » est défini **une seule fois** |
| `setup-java` + `cache: maven` | JDK 21, et cache des dépendances (le 2e run est bien plus rapide) |
| `mvn -B verify` | Compilation, 3 niveaux de tests, rapport JaCoCo |
| `GITHUB_STEP_SUMMARY` | Couverture affichée dans le résumé du run |
| `upload-artifact` (`if: always()`) | Rapports téléchargeables, **surtout** quand ça échoue |

## 3.3 Configuration du dépôt (une fois par binôme)

**Settings → Branches → Add branch ruleset** (ou *Branch protection rule*) sur `main` :

- [x] Require a pull request before merging, **1 approbation**
- [x] Require status checks to pass, et choisir **`Build & tests`** (il apparaît après un premier run)
- [x] Block force pushes

**Settings → Secrets and variables → Actions → Variables** : les variables fournies par
le formateur (elles serviront pour l'infra et le CD) :

| Variable | Exemple |
|---|---|
| `BINOME` | `b1` |
| `GCP_PROJECT_ID` | `formation-devops-2026` |
| `GCP_REGION` | `europe-west1` |
| `GCP_WIF_PROVIDER` | `projects/123…/locations/global/workloadIdentityPools/github-pool/providers/github-provider` |
| `GCP_DEPLOYER_SA` | `github-deployer@….iam.gserviceaccount.com` |
| `GCP_RUNTIME_SA` | `catalogue-runtime@….iam.gserviceaccount.com` |
| `TF_STATE_BUCKET` | `formation-devops-2026-tfstate` |

Ce sont des **variables**, pas des secrets : aucune n'est sensible. Grâce à Workload
Identity Federation, il n'y a **aucune clé** à stocker dans GitHub (voir [04](04-infra-as-code.md)).

## 3.4 Atelier : la MR de l'itération 1

1. Ouvrir la MR `feature/crud-produits` → `main`. Le [template](../.github/pull_request_template.md) se remplit automatiquement : compléter la story et la checklist.
2. Observer la CI tourner (onglet *Checks*).
3. **Revue croisée** : le binôme b1 relit la MR de b2, et inversement. Consigne : au moins un commentaire constructif (nommage, test manquant, cas limite).
4. **Exercice formateur** : pousser un commit qui casse un test. La CI devient rouge et le bouton *Merge* est bloqué. On corrige, ça repasse au vert.
5. Merger (*Squash and merge* : un commit propre par story sur `main`).

## Points de discussion

- Que vérifie la machine, que vérifie l'humain ? (la CI : que ça marche ; la revue : que ce soit compréhensible et que ce soit la bonne chose)
- Pourquoi la CI rejoue-t-elle les tests alors que je les ai lancés en local ? (environnement propre, reproductible, impossible à oublier)
