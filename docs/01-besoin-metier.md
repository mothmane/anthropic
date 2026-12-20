# 1. Du besoin métier au backlog

> Séquence 9h30 – 10h15 · Le formateur joue le **Product Owner (PO)**.

## 1.1 Expression du besoin (lue par le PO)

> « Notre enseigne vend du matériel informatique en ligne. Aujourd'hui, l'équipe
> marketing gère le catalogue dans un tableur partagé, envoyé par mail au site web
> chaque soir. Il y a des doublons, des prix faux, et personne ne sait quelle
> version est la bonne.
>
> On veut un **service de catalogue** : une API que le back-office et le site
> appelleront directement. Pour commencer, on veut juste pouvoir **créer,
> consulter, modifier et supprimer** des produits. Un produit a un nom, une
> description et un prix.
>
> La direction veut une **démo cet après-midi, en ligne**, pas sur le poste d'un
> développeur. Et ensuite on veut pouvoir livrer des évolutions **souvent et sans
> risque**. »

**Exercice (10 min, binômes) :** relever dans ce texte ce qui est un *besoin* et ce qui est une *contrainte*.

| Besoins | Contraintes (non fonctionnelles) |
|---|---|
| Créer, consulter, lister, modifier, supprimer un produit | Démo en ligne aujourd'hui → **déploiement automatisé** |
| Un produit = nom, description, prix | Livrer souvent et sans risque → **tests automatisés, CI/CD** |
| Une seule source de vérité | Accessible par d'autres applications → **API REST** |

## 1.2 User stories et critères d'acceptation

Format : *En tant que… je veux… afin de…*, puis des critères **Given / When / Then**.
Chaque critère deviendra **un test**.

### US1 · Créer un produit
*En tant que gestionnaire du catalogue, je veux ajouter un produit, afin qu'il soit visible du site.*

- **Given** un produit valide, **when** je fais `POST /api/products`, **then** je reçois `201 Created`, le produit avec son `id`, et un header `Location`.

### US2 · Consulter un produit
*En tant que site web, je veux récupérer un produit par son identifiant, afin d'afficher sa fiche.*

- **Given** un produit existant, **when** `GET /api/products/{id}`, **then** `200` et le produit.
- **Given** un id inconnu, **when** `GET /api/products/{id}`, **then** `404` avec un message lisible.

### US3 · Lister les produits
*En tant que site web, je veux la liste des produits, afin d'afficher le catalogue.*

- **When** `GET /api/products`, **then** `200` et la liste (éventuellement vide).

### US4 · Modifier un produit
*En tant que gestionnaire, je veux corriger un produit, afin que le site affiche la bonne information.*

- **Given** un produit existant, **when** `PUT /api/products/{id}`, **then** `200` et le produit modifié.
- **Given** un id inconnu, **then** `404`.

### US5 · Supprimer un produit
*En tant que gestionnaire, je veux retirer un produit, afin qu'il ne soit plus vendu.*

- **Given** un produit existant, **when** `DELETE /api/products/{id}`, **then** `204 No Content`, et un `GET` ensuite renvoie `404`.
- **Given** un id inconnu, **then** `404`.

## 1.3 Découpage en itérations

On ne livre pas tout d'un coup : on livre **le plus petit incrément qui a de la valeur**, on le montre, on récupère du feedback.

| Itération | Contenu | Objectif de démo |
|---|---|---|
| **1 · MVP** | US1 à US5 : CRUD, pas de règles métier | « Le catalogue existe et il est en ligne » |
| **2 · Fiabilisation** | US6 validation, US7 catégories, et un réglage du déploiement | « On ne peut plus saisir de données fausses, on peut filtrer » |

> Pourquoi la validation n'est-elle pas dans l'itération 1 ? Parce que le PO a
> priorisé : il veut d'abord **voir** le service en ligne. C'est un choix métier,
> pas technique. Les stories de l'itération 2 sont décrites dans
> [06-iteration-2.md](06-iteration-2.md) et ne sont révélées qu'à 16h.

## 1.4 Definition of Done (DoD)

Une story est « finie » quand :

1. ses critères d'acceptation sont couverts par des tests automatisés ;
2. le code est passé par une Merge Request **relue** par l'autre binôme ;
3. la CI est verte ;
4. elle est **déployée** et démontrable sur l'URL publique.

« Ça marche sur ma machine » ne fait pas partie de la DoD.
