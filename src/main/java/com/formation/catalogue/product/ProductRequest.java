package com.formation.catalogue.product;

import java.math.BigDecimal;

/** Corps des requêtes POST et PUT. */
public record ProductRequest(String name, String description, BigDecimal price) {
}
