# Catalogue produits · Formation « du besoin à la production » en une journée

Projet fil rouge d'une formation de niveau Master : une API REST Spring Boot,
livrée en **2 itérations** comme en entreprise.

```
besoin métier → user stories → TDD → Merge Request → CI → Terraform → image → Artifact Registry → Cloud Run → démo → itération 2
```

Ce dépôt est le **dépôt de référence** du formateur : l'état complet à la fin de
l'itération 1, plus le corrigé de l'itération 2 sous forme de patchs.

## Le parcours

| # | Séquence | Document |
|---|---|---|
| 0 | Planning, préparation, plan B, rétro | [docs/00-planning-journee.md](docs/00-planning-journee.md) |
| 1 | Besoin métier, user stories, itérations | [docs/01-besoin-metier.md](docs/01-besoin-metier.md) |
| 2 | Itération 1 en TDD | [docs/02-tdd-iteration-1.md](docs/02-tdd-iteration-1.md) |
| 3 | CI et Merge Request | [docs/03-ci-merge-request.md](docs/03-ci-merge-request.md) |
| 4 | Infra as Code (Terraform) | [docs/04-infra-as-code.md](docs/04-infra-as-code.md) |
| 5 | Image, registry, déploiement, démo | [docs/05-image-registry-deploiement.md](docs/05-image-registry-deploiement.md) |
| 6 | Itération 2 en autonomie, corrigé | [docs/06-iteration-2.md](docs/06-iteration-2.md) |

## L'API (itération 1)

| Verbe | Route | Succès | Erreur |
|---|---|---|---|
| `POST` | `/api/products` | `201` + `Location` | |
| `GET` | `/api/products/{id}` | `200` | `404` |
| `GET` | `/api/products` | `200` | |
| `PUT` | `/api/products/{id}` | `200` | `404` |
| `DELETE` | `/api/products/{id}` | `204` | `404` |

Les erreurs suivent le format standard *Problem Details* (RFC 9457). Exemples prêts à jouer dans [api.http](api.http).

## Démarrage rapide

Prérequis : Java 21, Maven 3.9 (Docker seulement pour construire l'image en local).

```bash
mvn verify                 # 18 tests : unitaires, web, intégration boîte noire + couverture JaCoCo
mvn spring-boot:run        # http://localhost:8080/api/products
mvn spring-boot:build-image   # image catalogue:1.0.0 via Buildpacks, sans Dockerfile
```

## Stack

| Domaine | Choix |
|---|---|
| Application | Spring Boot 4.1, Java 21, Spring Data JPA, H2 en mémoire, Actuator |
| Tests | JUnit 5, Mockito, `@WebMvcTest`, `WebTestClient` (boîte noire, port aléatoire), JaCoCo |
| Image | Cloud Native Buildpacks (`spring-boot:build-image`) |
| CI/CD | GitHub Actions : `ci.yml` (MR), `cd.yml` (main), `infra.yml` (Terraform) |
| Cloud | GCP : Artifact Registry, Cloud Run, Workload Identity Federation (aucune clé stockée) |
| IaC | Terraform : `infra/bootstrap` (socle formateur), `infra/app` (service du binôme) |

## Arborescence

```
.github/
  workflows/ci.yml             build + tests sur chaque MR (réutilisé par le CD)
  workflows/cd.yml             main → image → Artifact Registry → Cloud Run → smoke test
  workflows/infra.yml          plan en commentaire de MR, apply au merge
  pull_request_template.md     story + Definition of Done
infra/
  bootstrap/                   socle GCP, appliqué une fois par le formateur
  app/                         service Cloud Run du binôme, modifié par MR
src/main/java/.../product/     Controller → Service → Repository
src/test/java/.../product/     3 niveaux de tests
docs/                          déroulé de la journée, une page par séquence
docs/solutions/                corrigé de l'itération 2 (patchs git)
scripts/creer-depot-etudiant.sh   génère le squelette de départ d'un binôme
api.http                       requêtes de démo
```

## Préparer la journée (formateur)

```bash
# 1. Un squelette par binôme, à pousser dans un dépôt GitHub vide
scripts/creer-depot-etudiant.sh ../catalogue-b1

# 2. Le socle GCP, avec la liste des dépôts autorisés à déployer
cd infra/bootstrap && cp terraform.tfvars.example terraform.tfvars   # puis éditer
terraform init && terraform apply
terraform output github_variables    # variables à créer dans chaque dépôt, + BINOME=b1
```

Le détail est dans la checklist de [docs/00-planning-journee.md](docs/00-planning-journee.md).
