# 2. Itération 1 en TDD

> Séquence 10h30 – 12h30

## 2.1 Le cycle

```
   ┌──────────► RED : écrire UN test qui échoue (il décrit le comportement attendu)
   │               │
   │               ▼
   │           GREEN : écrire le MINIMUM de code pour le faire passer
   │               │
   │               ▼
   └─────────── REFACTOR : nettoyer, les tests restent verts
```

Règles à afficher au mur :

1. Pas de code de production sans un test rouge qui le réclame.
2. On lance les tests **à chaque étape** (`mvn test`) : voir le rouge fait partie de l'exercice.
3. Un commit par cycle vert : `git commit -m "US2 : GET /{id} renvoie 404 si absent"`.

## 2.2 La pyramide de tests du projet

| Niveau | Classe | Ce qu'on teste | Vitesse |
|---|---|---|---|
| Unitaire | `ProductServiceTest` | La logique métier, le repository est simulé (Mockito) | ~0,3 s |
| Web (slice) | `ProductControllerTest` | Le contrat HTTP : verbes, codes, JSON. Le service est simulé (`@MockitoBean`) | ~3 s |
| Intégration, boîte noire | `ProductApiIntegrationTest` | L'appli démarre **pour de vrai** sur un port aléatoire, `WebTestClient` l'appelle en HTTP | ~4 s |

Beaucoup de tests rapides en bas, peu de tests lents en haut. Le test boîte noire
rejoue **le scénario de la démo au PO** : s'il passe, la démo passera.

## 2.3 Démarrage

```bash
git switch -c feature/crud-produits
mvn test        # le squelette compile, 0 test
```

Architecture cible (à dessiner au tableau avant de coder) :

```
HTTP ──► ProductController ──► ProductService ──► ProductRepository ──► H2
          (contrat HTTP)        (règles métier)     (Spring Data JPA)
   ◄── ProductResponse (record)      ProductNotFoundException ──► GlobalExceptionHandler ──► 404
```

## 2.4 Ordre des cycles (une story à la fois)

L'ordre compte : chaque test ajoute **un seul** nouveau comportement.

| # | Story | Test RED | Code GREEN |
|---|---|---|---|
| 1 | US1 | `ProductServiceTest.create_saves_the_product_and_returns_it_with_its_id` | `Product`, `ProductRequest`, `ProductResponse`, `ProductRepository`, `ProductService.create` |
| 2 | US1 | `ProductControllerTest.post_creates_a_product_and_returns_201_with_location` | `ProductController.create` + header `Location` |
| 3 | US2 | `findById_returns_the_product_when_it_exists` | `ProductService.findById` |
| 4 | US2 | `findById_throws_when_the_product_does_not_exist` | `ProductNotFoundException` |
| 5 | US2 | `get_by_id_returns_404_when_the_product_does_not_exist` | `GlobalExceptionHandler` (Problem Details) |
| 6 | US3 | `findAll_returns_every_product` puis `get_all_returns_200_and_the_list` | `findAll` |
| 7 | US4 | `update_changes_the_fields_…` puis `update_throws_…`, puis les 2 tests web | `update` → **refactor** : extraire `getOrThrow(id)` |
| 8 | US5 | `delete_removes_…`, `delete_throws_…`, puis les 2 tests web | `delete` |
| 9 | Toutes | `ProductApiIntegrationTest.full_product_lifecycle` | Rien ! S'il est rouge, une couche est mal câblée |

**Démo en direct par le formateur :** cycles 1 à 5 (≈ 40 min), en commentant chaque rouge.
**Les binômes :** cycles 6 à 9 (≈ 1 h), un pilote au clavier, un copilote, on échange à chaque story.

### Exemple commenté, cycle 4 (RED)

```java
@Test
void findById_throws_when_the_product_does_not_exist() {
    when(repository.findById(99L)).thenReturn(Optional.empty());   // Given

    assertThatThrownBy(() -> service.findById(99L))               // When
            .isInstanceOf(ProductNotFoundException.class)          // Then
            .hasMessageContaining("99");
}
```

`mvn test` → **erreur de compilation** : `ProductNotFoundException` n'existe pas. C'est
un rouge valable. On crée la classe, on écrit `orElseThrow(...)`, et c'est vert.

### Exemple commenté, cycle 5 : le test web

```java
@Test
void get_by_id_returns_404_when_the_product_does_not_exist() throws Exception {
    when(service.findById(99L)).thenThrow(new ProductNotFoundException(99L));

    mockMvc.perform(get("/api/products/99"))
            .andExpect(status().isNotFound())
            .andExpect(jsonPath("$.detail").value("Produit 99 introuvable"));
}
```

Rouge : Spring renvoie `500`. Il faut traduire l'exception métier en `404` : c'est le
rôle du `@RestControllerAdvice`, qui produit un JSON standard (RFC 9457) :

```json
{"type":"about:blank","title":"Not Found","status":404,"detail":"Produit 99 introuvable","instance":"/api/products/99"}
```

### Le test boîte noire (cycle 9)

```java
@SpringBootTest(webEnvironment = RANDOM_PORT)   // vrai serveur Tomcat, port libre
@AutoConfigureWebTestClient
class ProductApiIntegrationTest {

    @Autowired
    private WebTestClient client;

    @Test
    void full_product_lifecycle() {
        URI location = client.post().uri("/api/products")
                .contentType(MediaType.APPLICATION_JSON)
                .bodyValue("""
                        {"name": "Écran", "description": "27 pouces", "price": 249.00}
                        """)
                .exchange()
                .expectStatus().isCreated()
                .expectBody().returnResult()
                .getResponseHeaders().getLocation();
        // ... GET, PUT, GET all, DELETE, puis GET -> 404
    }
}
```

Point à discuter : ce test **ignore tout du code**. On pourrait réécrire l'appli en
Go, il resterait valable. C'est ce qui en fait un bon filet de sécurité pour refactorer.

## 2.5 Fin de séquence

```bash
mvn verify                                   # tests + rapport de couverture
# rapport de couverture : target/site/jacoco/index.html (attendu > 90 %)
mvn spring-boot:run                          # puis jouer api.http
git push -u origin feature/crud-produits     # la MR, c'est pour 13h30
```

## Pièges fréquents

| Symptôme | Cause |
|---|---|
| `No qualifying bean of type ProductService` dans `@WebMvcTest` | Oubli du `@MockitoBean` : le slice web ne charge pas les services |
| `500` au lieu de `404` | `GlobalExceptionHandler` hors du package `com.formation.catalogue` (pas scanné) |
| `Location` contient `null` | `create` renvoie le produit **avant** `save` (id pas encore attribué) |
| `UnnecessaryStubbingException` | Un `when(...)` inutile dans le test : Mockito strict le signale, c'est voulu |
