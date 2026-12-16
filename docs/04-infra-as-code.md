# 4. Infrastructure as Code avec Terraform

> Séquence 14h15 – 14h45

## 4.0 L'idée

On ne crée pas l'infrastructure à la main dans la console GCP : on la **décrit dans
du code**, versionné dans Git, relu en Merge Request, appliqué par le pipeline.

| Console à la main | Terraform |
|---|---|
| Qui a changé quoi ? Personne ne sait | `git log infra/` |
| Recréer l'environnement = refaire 40 clics | `terraform apply` |
| Le changement part en prod sans relecture | Le `plan` est relu dans la MR **avant** |

## 4.1 Deux couches, deux propriétaires

```
infra/
├── bootstrap/   ← SOCLE : équipe plateforme (le formateur), appliqué une fois, à la main
│                  APIs, Artifact Registry, bucket des states, comptes de service, WIF
└── app/         ← APPLICATION : l'équipe (le binôme), appliqué par le pipeline
                   Le service Cloud Run catalogue-bX : mémoire, instances, accès public
```

Pourquoi deux couches ? **Le problème de l'œuf et de la poule** : le pipeline a
besoin de WIF et d'un compte de service pour s'authentifier… qui doivent donc exister
*avant* le pipeline. En entreprise, ce socle appartient à l'équipe plateforme, et
les équipes produit n'ont pas les droits pour le modifier.

### Le socle (formateur)

```bash
cd infra/bootstrap
cp terraform.tfvars.example terraform.tfvars      # projet + liste des dépôts des binômes
gcloud auth application-default login
terraform init
terraform plan
terraform apply
terraform output github_variables                 # à recopier dans chaque dépôt GitHub
```

Ce qu'il crée, et pourquoi :

| Ressource | Pourquoi |
|---|---|
| `google_artifact_registry_repository` | Le registry Docker privé, avec nettoyage auto (10 dernières versions) |
| `google_storage_bucket` (versionné) | Les states Terraform de la couche `app`, un préfixe par binôme |
| `google_service_account.deployer` | L'identité du pipeline, avec des droits **au plus juste** |
| `google_service_account.runtime` | L'identité de l'appli sur Cloud Run, **sans aucun droit** |
| `google_iam_workload_identity_pool(_provider)` | GitHub → GCP **sans clé JSON** (voir ci-dessous) |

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

## 4.2 La couche app (binômes)

Lire ensemble [`infra/app/main.tf`](../infra/app/main.tf). Trois points clés :

**1. Le state est partagé et distant.** `backend "gcs" {}` : le pipeline passe le
bucket et le préfixe `app/bX`. Le state n'est jamais sur un poste, et deux runs ne
peuvent pas l'écrire en même temps (verrou GCS, plus `concurrency` dans le workflow).

**2. Terraform gère l'infra, le pipeline gère la version.**

```hcl
lifecycle {
  ignore_changes = [template[0].containers[0].image, ...]
}
```

Terraform crée le service avec une image de démarrage (`hello`). Ensuite c'est le CD
qui déploie les vraies images. Sans `ignore_changes`, chaque `terraform apply`
ramènerait la prod à l'image `hello`. **Question à poser aux étudiants** avant de
montrer la réponse : « qu'arrive-t-il au prochain apply si on enlève ce bloc ? »

**3. Les réglages que l'équipe fait évoluer sont des variables** (`min_instances`,
`max_instances`, `memory`), avec des valeurs par défaut raisonnables. `max_instances = 2`
protège la facture.

## 4.3 Le workflow Infra

[`.github/workflows/infra.yml`](../.github/workflows/infra.yml), déclenché seulement si `infra/app/**` change :

| Événement | Étapes |
|---|---|
| MR | `fmt -check` → `init` → `validate` → `plan` → **plan publié en commentaire de la MR** |
| Merge sur `main` | Les mêmes, puis `apply` du plan calculé |

## 4.4 Atelier

1. Copier `infra/app/` et `infra.yml` depuis le dépôt de référence, sur une branche `feature/infra`.
2. Ouvrir la MR et lire le commentaire `Terraform plan : Plan: 2 to add, 0 to change, 0 to destroy.`
3. Revue croisée **du plan**, pas seulement du code : « est-ce bien ce qu'on veut créer ? »
4. Merger, regarder l'`apply`, puis ouvrir l'URL affichée dans le résumé du run : la page *hello* de Cloud Run s'affiche. Le service existe, il reste à y mettre notre API.

## Pièges fréquents

| Symptôme | Cause |
|---|---|
| `Permission 'iam.serviceAccounts.getAccessToken' denied` | Dépôt absent de `github_repositories` dans le socle, ou faute de frappe dans `owner/repo` |
| `Error acquiring the state lock` | Un run précédent a été annulé : `terraform force-unlock <id>` (formateur) |
| `allUsers` refusé (`FAILED_PRECONDITION`) | Politique d'organisation *Domain restricted sharing* : voir la checklist du [planning](00-planning-journee.md) |
| `Error 409: already exists` | Le CD a tourné **avant** l'infra et a créé le service lui-même : `terraform import` ou supprimer le service |
