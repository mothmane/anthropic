package com.formation.catalogue.product;

import java.math.BigDecimal;

/** Représentation d'un produit renvoyée par l'API. */
public record ProductResponse(Long id, String name, String description, BigDecimal price) {

    static ProductResponse from(Product product) {
        return new ProductResponse(
                product.getId(),
                product.getName(),
                product.getDescription(),
                product.getPrice());
    }
}
