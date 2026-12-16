package com.formation.catalogue.product;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webtestclient.autoconfigure.AutoConfigureWebTestClient;
import org.springframework.http.MediaType;
import org.springframework.test.web.reactive.server.WebTestClient;

import java.net.URI;

import static org.springframework.boot.test.context.SpringBootTest.WebEnvironment.RANDOM_PORT;

/**
 * Test d'intégration "boîte noire" : l'application démarre pour de vrai sur un port
 * aléatoire et on l'appelle en HTTP, comme le ferait un client de l'API.
 * Aucun accès au code interne : seul le contrat HTTP compte.
 * Il rejoue le scénario de la démo au PO, de la création à la suppression.
 */
@SpringBootTest(webEnvironment = RANDOM_PORT)
@AutoConfigureWebTestClient
class ProductApiIntegrationTest {

    @Autowired
    private WebTestClient client;

    @Test
    void full_product_lifecycle() {
        // Création
        URI location = client.post().uri("/api/products")
                .contentType(MediaType.APPLICATION_JSON)
                .bodyValue("""
                        {"name": "Écran", "description": "27 pouces", "price": 249.00}
                        """)
                .exchange()
                .expectStatus().isCreated()
                .expectHeader().exists("Location")
                .expectBody().returnResult()
                .getResponseHeaders().getLocation();

        // Consultation
        client.get().uri(location)
                .exchange()
                .expectStatus().isOk()
                .expectBody().jsonPath("$.name").isEqualTo("Écran");

        // Modification
        client.put().uri(location)
                .contentType(MediaType.APPLICATION_JSON)
                .bodyValue("""
                        {"name": "Écran 4K", "description": "27 pouces", "price": 329.00}
                        """)
                .exchange()
                .expectStatus().isOk()
                .expectBody().jsonPath("$.name").isEqualTo("Écran 4K");

        // Liste
        client.get().uri("/api/products")
                .exchange()
                .expectStatus().isOk()
                .expectBody().jsonPath("$[?(@.name == 'Écran 4K')]").exists();

        // Suppression, puis le produit n'existe plus
        client.delete().uri(location)
                .exchange()
                .expectStatus().isNoContent();

        client.get().uri(location)
                .exchange()
                .expectStatus().isNotFound()
                .expectBody().jsonPath("$.status").isEqualTo(404);
    }

    @Test
    void health_endpoint_is_up() {
        client.get().uri("/actuator/health")
                .exchange()
                .expectStatus().isOk()
                .expectBody().jsonPath("$.status").isEqualTo("UP");
    }
}
