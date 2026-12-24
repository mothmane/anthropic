# 0. Planning de la journée et notes formateur

## Objectif pédagogique

Vivre en une journée le cycle complet d'une fonctionnalité en entreprise :
**besoin métier → backlog → TDD → Merge Request → CI → image → registry → déploiement scripté → démo → itération suivante**.

## Organisation

- **Binômes**, un dépôt GitHub par binôme (identifiant `b1`, `b2`…).
- **Un projet GCP partagé**, préparé par le formateur. Chaque binôme a son image et son service Cloud Run `catalogue-bX`.
- Le formateur joue le **Product Owner** et l'**équipe plateforme** (il gère le socle GCP).
- Ce dépôt est le **dépôt de référence** (corrigé complet). Les étudiants partent d'un squelette, généré par `scripts/creer-depot-etudiant.sh`.

## Déroulé

| Horaire | Séquence | Support | Livrable |
|---|---|---|---|
| 9h00 – 9h15 | **0. Cadrage** : rôles, cycle de vie d'une fonctionnalité, outillage | ce document | — |
| 9h15 – 10h15 | **1. Besoin métier → backlog** : du cahier des charges et du cycle en V à l'agilité, user stories, critères d'acceptation, itérations, DoD | [01](01-besoin-metier.md) | Backlog |
| 10h15 – 10h30 | *Pause* | | |
| 10h30 – 12h30 | **2. Itération 1 en TDD** : Red → Green → Refactor, endpoint par endpoint | [02](02-tdd-iteration-1.md) | 5 endpoints testés |
| 12h30 – 13h30 | *Déjeuner* | | |
| 13h30 – 14h15 | **3. CI et Merge Request** : workflow sur MR, protection de `main`, revue croisée | [03](03-ci-merge-request.md) | MR revue et mergée |
| 14h15 – 14h45 | **4. Socle GCP et déploiement shell** : WIF, `deploy.sh`, pourquoi pas Terraform aujourd'hui | [04](04-socle-gcp-deploiement.md) | Script de déploiement relu |
| 14h45 – 15h15 | **5. Image et registry** : Buildpacks, tag SHA, Artifact Registry | [05](05-image-registry-deploiement.md) | Image publiée |
| 15h15 – 15h30 | *Pause* | | |
| 15h30 – 16h00 | **6. Déploiement et démo** : CD vers Cloud Run, smoke test, sprint review | [05](05-image-registry-deploiement.md) | URL publique |
| 16h00 – 17h00 | **7. Itération 2 en autonomie** : nouveau besoin, toute la boucle | [06](06-iteration-2.md) | v2 en production |
| 17h00 – 17h30 | **8. Rétrospective** | ci-dessous | — |

## Checklist de préparation (J-7 à J-1)

- [ ] Projet GCP avec facturation active, et un **budget avec alerte** (quelques euros suffisent).
- [ ] Vérifier que la politique d'organisation autorise `allUsers` sur Cloud Run (*Domain restricted sharing*). Sinon, utiliser un projet hors organisation.
- [ ] Créer les dépôts des binômes : `scripts/creer-depot-etudiant.sh` (voir le [README](../README.md)).
- [ ] Lancer le socle : `scripts/gcp-setup.sh` (voir [04](04-socle-gcp-deploiement.md#le-socle-formateur)), avec la liste des dépôts.
- [ ] Dans chaque dépôt : créer les **variables** GitHub (affichées à la fin du script de socle, plus `BINOME`).
- [ ] Faire un tour complet avec un dépôt de test : MR → CI → merge → CD → URL.
- [ ] Postes étudiants : Java 21, Maven, Git, IDE, `curl` (Docker optionnel, utile seulement pour lancer l'image en local).

## Plan B (si ça casse le jour J)

| Problème | Repli |
|---|---|
| Réseau de l'école bloque Maven Central | Dépôt avec `~/.m2` pré-rempli sur clé USB, `mvn -o` |
| Quota ou facturation GCP | Le formateur déploie un service commun, les binômes s'arrêtent à l'image publiée |
| Un binôme est en retard | Il récupère les fichiers de l'étape depuis le dépôt de référence (l'historique Git suit les étapes) |

## Rétrospective (17h00 – 17h30)

Format **Start / Stop / Continue** sur post-it, puis discussion des écarts avec la vraie vie :

- **Environnements** : ici une seule prod. En entreprise, dev → recette → prod, avec la *même image* promue d'un environnement à l'autre.
- **Stratégie de branches** : trunk-based (ce qu'on a fait) contre GitFlow.
- **Infrastructure** : un script shell aujourd'hui, pour le temps et la démo. En vrai : Terraform, avec un `plan` relu avant chaque changement.
- **Base de données** : H2 en mémoire est perdue à chaque déploiement. En vrai : Cloud SQL et migrations (Flyway, Liquibase).
- **Sécurité** : API publique pour la démo. En vrai : authentification, scan de l'image, secrets dans Secret Manager.
- **Observabilité** : logs, métriques, alertes. Comment sait-on que la prod va bien sans regarder ?
