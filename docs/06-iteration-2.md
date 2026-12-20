# 6. Itération 2 : toute la boucle, en autonomie

> Séquence 16h00 – 17h00 · Le formateur n'intervient qu'en cas de blocage.

## 6.1 Le nouveau besoin (lu par le PO)

> « Bravo pour la démo. Mais en la regardant, on a vu qu'on pouvait créer un produit
> **sans nom** ou avec un **prix négatif** : ça ne doit pas arriver. Et le site veut
> afficher les produits **par catégorie** (périphériques, écrans…).
>
> Autre chose : pendant la démo, le premier appel a mis 8 secondes. Lundi on montre
> ça au comité de direction, je ne veux **pas d'attente au premier appel**. »

## 6.2 Les stories

### US6 · Refuser un produit invalide
*En tant que gestionnaire, je veux être prévenu si je saisis un produit incorrect, afin de ne pas polluer le catalogue.*

- **Given** un nom vide ou absent, **when** `POST` ou `PUT`, **then** `400` et le champ `name` en erreur.
- **Given** un prix absent, nul ou négatif, **then** `400` et le champ `price` en erreur.
- Le format de la réponse :
  ```json
  {"title":"Bad Request","status":400,"detail":"Le produit envoyé est invalide",
   "errors":{"name":"le nom est obligatoire","price":"le prix doit être strictement positif"}}
  ```

### US7 · Filtrer par catégorie
*En tant que site web, je veux les produits d'une catégorie, afin d'afficher un rayon.*

- Un produit a désormais une `category` (facultative).
- **When** `GET /api/products?category=peripheriques`, **then** seulement les produits de cette catégorie, **sans tenir compte de la casse**.
- Sans paramètre, `GET /api/products` renvoie toujours tout (non-régression).

### INFRA-1 · Pas de démarrage à froid
*En tant que PO, je veux que l'API réponde immédiatement, même au premier appel.*

- Une instance Cloud Run reste toujours démarrée : `MIN_INSTANCES=1` dans `scripts/deploy.sh`.
- **Discussion coût** : une instance permanente est facturée en continu. Le PO doit le savoir et l'accepter : c'est un arbitrage métier, pas seulement technique.

## 6.3 La boucle à refaire seuls

```
1. Découper : 3 branches, 3 MR (feature/us6-validation, feature/us7-categorie, feature/min-instances)
2. TDD      : RED → GREEN → REFACTOR, sur chaque critère d'acceptation
3. MR       : template rempli, CI verte, revue par l'autre binôme
4. Merge    : le CD part tout seul (y compris pour INFRA-1)
5. Démo     : rejouer les critères sur l'URL publique
```

## 6.4 Indices (à donner seulement si un binôme bloque)

**US6**
- Ajouter `@NotBlank` et `@NotNull @Positive` sur les champs de `ProductRequest` (dépendance `spring-boot-starter-validation`, déjà présente).
- Ajouter `@Valid` devant `@RequestBody` dans le contrôleur.
- Le premier test (`400` sur nom vide) passera presque tout seul. Le `jsonPath("$.errors.name")`, lui, exige un `@ExceptionHandler(MethodArgumentNotValidException.class)` dans `GlobalExceptionHandler`.
- Test utile : `verifyNoInteractions(service)` prouve qu'une requête invalide n'atteint jamais le service.

**US7**
- Commencer par le test le plus bas : un `@DataJpaTest` sur `findByCategoryIgnoreCase`. Spring Data **génère la requête à partir du nom** de la méthode.
- Puis le service : `findAll(String category)`, qui choisit la bonne méthode du repository.
- Puis le contrôleur : `@RequestParam(required = false) String category`.
- Les tests de l'itération 1 qui appellent `findAll()` ne compilent plus : c'est normal, on les adapte (c'est le refactoring guidé par les tests).

**INFRA-1**
- Une seule ligne dans `scripts/deploy.sh` : `MIN_INSTANCES=1`. Au merge, le CD redéploie avec le nouveau réglage.
- Vérifier dans la console Cloud Run (onglet *Révisions*) que la nouvelle révision a bien 1 instance minimum.
- En revue : la MR doit dire ce que ça coûte. Avec Terraform, le `plan` l'aurait montré (`1 to change`) ; ici, c'est au relecteur de lire le diff.

## 6.5 Corrigé

Le corrigé complet est fourni sous forme de patchs, applicables sur le dépôt de référence :

```bash
git switch -c iteration-2
git apply docs/solutions/iteration-2-code.patch     # US6 + US7 (code ET tests)
git apply docs/solutions/iteration-2-deploy.patch   # INFRA-1
mvn verify                                          # 25 tests verts
```

| Fichier | Changement |
|---|---|
| `ProductRequest` | Contraintes de validation, champ `category` |
| `Product`, `ProductResponse` | Champ `category` |
| `ProductRepository` | `findByCategoryIgnoreCase` |
| `ProductService` | `findAll(String category)` |
| `ProductController` | `@Valid`, paramètre `category` |
| `GlobalExceptionHandler` | `400` avec la map `errors` |
| Tests | +4 tests web, +1 test de service, +1 `@DataJpaTest`, +1 test boîte noire |
| `scripts/deploy.sh` | `MIN_INSTANCES` passe de 0 à 1 |

## 6.6 Bonus pour les binômes rapides

1. **Rollback** : redéployer la révision précédente.
   ```bash
   gcloud run services update-traffic catalogue-b1 --region europe-west1 --to-revisions <REVISION>=100
   ```
   Puis discuter : pourquoi un rollback par la console est-il dangereux ? (le prochain CD écrase tout : la vraie correction passe par un `git revert` et une MR)
2. **Validation humaine** : ajouter un *required reviewer* sur l'environnement `production`.
3. **Nettoyage** : écrire `scripts/teardown.sh`, qui supprime le service (`gcloud run services delete`). Discuter : qu'est-ce que `terraform destroy` aurait fait de mieux ? (il connaît toutes les ressources créées, sans qu'on les liste)
4. **Pagination** : `GET /api/products?page=0&size=20` avec `Pageable`. Écrire la story et ses critères **avant** de coder.
