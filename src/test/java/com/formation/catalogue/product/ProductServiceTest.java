package com.formation.catalogue.product;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.test.util.ReflectionTestUtils;

import java.math.BigDecimal;
import java.util.List;
import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

/** Tests unitaires : la logique du service, sans Spring ni base de données. */
@ExtendWith(MockitoExtension.class)
class ProductServiceTest {

    @Mock
    private ProductRepository repository;

    @InjectMocks
    private ProductService service;

    // --- US1 : créer un produit ---

    @Test
    void create_saves_the_product_and_returns_it_with_its_id() {
        when(repository.save(any(Product.class)))
                .thenAnswer(invocation -> withId(invocation.getArgument(0), 1L));

        ProductResponse created = service.create(
                new ProductRequest("Clavier", "Clavier mécanique", new BigDecimal("89.90")));

        assertThat(created.id()).isEqualTo(1L);
        assertThat(created.name()).isEqualTo("Clavier");
        assertThat(created.price()).isEqualByComparingTo("89.90");
    }

    // --- US2 : consulter un produit ---

    @Test
    void findById_returns_the_product_when_it_exists() {
        when(repository.findById(1L)).thenReturn(Optional.of(keyboard(1L)));

        ProductResponse found = service.findById(1L);

        assertThat(found.name()).isEqualTo("Clavier");
    }

    @Test
    void findById_throws_when_the_product_does_not_exist() {
        when(repository.findById(99L)).thenReturn(Optional.empty());

        assertThatThrownBy(() -> service.findById(99L))
                .isInstanceOf(ProductNotFoundException.class)
                .hasMessageContaining("99");
    }

    // --- US3 : lister les produits ---

    @Test
    void findAll_returns_every_product() {
        when(repository.findAll()).thenReturn(List.of(keyboard(1L), mouse(2L)));

        List<ProductResponse> all = service.findAll();

        assertThat(all).extracting(ProductResponse::name).containsExactly("Clavier", "Souris");
    }

    // --- US4 : modifier un produit ---

    @Test
    void update_changes_the_fields_of_an_existing_product() {
        when(repository.findById(1L)).thenReturn(Optional.of(keyboard(1L)));
        when(repository.save(any(Product.class))).thenAnswer(invocation -> invocation.getArgument(0));

        ProductResponse updated = service.update(1L,
                new ProductRequest("Clavier RGB", "Rétroéclairé", new BigDecimal("99.90")));

        assertThat(updated.id()).isEqualTo(1L);
        assertThat(updated.name()).isEqualTo("Clavier RGB");
        assertThat(updated.price()).isEqualByComparingTo("99.90");
    }

    @Test
    void update_throws_when_the_product_does_not_exist() {
        when(repository.findById(99L)).thenReturn(Optional.empty());

        assertThatThrownBy(() -> service.update(99L,
                new ProductRequest("X", "X", BigDecimal.ONE)))
                .isInstanceOf(ProductNotFoundException.class);
    }

    // --- US5 : supprimer un produit ---

    @Test
    void delete_removes_an_existing_product() {
        when(repository.existsById(1L)).thenReturn(true);

        service.delete(1L);

        verify(repository).deleteById(1L);
    }

    @Test
    void delete_throws_when_the_product_does_not_exist() {
        when(repository.existsById(99L)).thenReturn(false);

        assertThatThrownBy(() -> service.delete(99L))
                .isInstanceOf(ProductNotFoundException.class);
        verify(repository, never()).deleteById(any());
    }

    // --- jeux de données ---

    private static Product keyboard(Long id) {
        return withId(new Product("Clavier", "Clavier mécanique", new BigDecimal("89.90")), id);
    }

    private static Product mouse(Long id) {
        return withId(new Product("Souris", "Souris sans fil", new BigDecimal("29.90")), id);
    }

    /** Simule l'id que la base de données attribue à l'enregistrement. */
    private static Product withId(Product product, Long id) {
        ReflectionTestUtils.setField(product, "id", id);
        return product;
    }
}
