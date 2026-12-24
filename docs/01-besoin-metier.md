# 1. Du besoin métier au backlog

> Séquence 9h15 – 10h15 · Le formateur joue le **Product Owner (PO)**.

## 1.0 Introduction : comment un besoin arrive (15 min)

Avant de jouer le PO, raconter comment un besoin arrive « classiquement ». Slides 5 à 11 du deck.

1. **Le cahier des charges.** Le métier arrive avec un document de 300 pages minimum : ce dont il a
   besoin, ce dont il n'a pas besoin, ses rêves, plein d'idées. Il le pense parfait : « voilà mon besoin ».
2. **Le chiffrage à l'abaque.** « Ce type de logiciel coûte à peu près 1 200 jours-hommes. »
   Budget et planning sont figés avant la première ligne de code.
3. **Le cycle en V.** On descend en concevant (expression du besoin, spécifications, conception générale,
   conception détaillée), on code, puis on remonte en testant (tests unitaires, d'intégration, de validation,
   recette). Chaque niveau de test vérifie l'étape de conception en face. Avant la recette : aucune livraison.
4. **La livraison.** En retard ; pas ce que le client voulait (il a spécifié il y a un an) ; la spec
   n'était peut-être pas bonne ; deux lois ont pu passer entre-temps et rendre le projet illégal.
5. **L'agilité : feedback, feedback, feedback.** Une version minimale, livrée, observée chez les
   utilisateurs, puis des cycles courts : une cinquantaine de livraisons sur deux ans au lieu d'une.
6. **À chaque livraison, on va voir les utilisateurs** : comment ils l'utilisent, s'ils l'utilisent
   bien, quels besoins on n'avait pas vus. Ce feedback enrichit aussi tout ce qui n'est pas technique.

Transition : « Aujourd'hui, notre PO ne viendra pas avec 300 pages. On va vivre ce cycle en accéléré. »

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
