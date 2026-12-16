package com.formation.catalogue.product;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.http.MediaType;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import java.math.BigDecimal;
import java.util.List;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.doThrow;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** Tests de la couche web : contrat HTTP (verbes, codes, JSON), service simulé. */
@WebMvcTest(ProductController.class)
class ProductControllerTest {

    private static final String KEYBOARD_JSON = """
            {"name": "Clavier", "description": "Clavier mécanique", "price": 89.90}
            """;

    @Autowired
    private MockMvc mockMvc;

    @MockitoBean
    private ProductService service;

    @Test
    void post_creates_a_product_and_returns_201_with_location() throws Exception {
        when(service.create(any())).thenReturn(keyboard(1L));

        mockMvc.perform(post("/api/products")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(KEYBOARD_JSON))
                .andExpect(status().isCreated())
                .andExpect(header().string("Location", "http://localhost/api/products/1"))
                .andExpect(jsonPath("$.id").value(1))
                .andExpect(jsonPath("$.name").value("Clavier"));
    }

    @Test
    void get_by_id_returns_200_and_the_product() throws Exception {
        when(service.findById(1L)).thenReturn(keyboard(1L));

        mockMvc.perform(get("/api/products/1"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.name").value("Clavier"))
                .andExpect(jsonPath("$.price").value(89.90));
    }

    @Test
    void get_by_id_returns_404_when_the_product_does_not_exist() throws Exception {
        when(service.findById(99L)).thenThrow(new ProductNotFoundException(99L));

        mockMvc.perform(get("/api/products/99"))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.detail").value("Produit 99 introuvable"));
    }

    @Test
    void get_all_returns_200_and_the_list() throws Exception {
        when(service.findAll()).thenReturn(List.of(keyboard(1L), keyboard(2L)));

        mockMvc.perform(get("/api/products"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.length()").value(2));
    }

    @Test
    void put_returns_200_and_the_updated_product() throws Exception {
        when(service.update(eq(1L), any())).thenReturn(keyboard(1L));

        mockMvc.perform(put("/api/products/1")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(KEYBOARD_JSON))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.id").value(1));
    }

    @Test
    void put_returns_404_when_the_product_does_not_exist() throws Exception {
        when(service.update(eq(99L), any())).thenThrow(new ProductNotFoundException(99L));

        mockMvc.perform(put("/api/products/99")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(KEYBOARD_JSON))
                .andExpect(status().isNotFound());
    }

    @Test
    void delete_returns_204() throws Exception {
        mockMvc.perform(delete("/api/products/1"))
                .andExpect(status().isNoContent());

        verify(service).delete(1L);
    }

    @Test
    void delete_returns_404_when_the_product_does_not_exist() throws Exception {
        doThrow(new ProductNotFoundException(99L)).when(service).delete(99L);

        mockMvc.perform(delete("/api/products/99"))
                .andExpect(status().isNotFound());
    }

    private static ProductResponse keyboard(Long id) {
        return new ProductResponse(id, "Clavier", "Clavier mécanique", new BigDecimal("89.90"));
    }
}
