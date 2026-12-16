package com.formation.catalogue.product;

public class ProductNotFoundException extends RuntimeException {

    public ProductNotFoundException(Long id) {
        super("Produit " + id + " introuvable");
    }
}
