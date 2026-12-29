package tn.esprit.devops.controller;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import java.util.List;
import java.util.Optional;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

import tn.esprit.devops.entity.Product;
import tn.esprit.devops.repository.ProductRepository;

// Tests unitaires purs : le repository est simule (mock), aucune base de donnees
class ProductControllerTest {

    private ProductRepository repository;
    private ProductController controller;

    @BeforeEach
    void setUp() {
        repository = mock(ProductRepository.class);
        controller = new ProductController(repository);
    }

    @Test
    void findAllRetourneTousLesProduits() {
        when(repository.findAll()).thenReturn(List.of(new Product("Clavier", 45.5), new Product("Souris", 20)));
        assertThat(controller.findAll()).hasSize(2);
    }

    @Test
    void findByIdRetourne404SiAbsent() {
        when(repository.findById(99L)).thenReturn(Optional.empty());
        assertThat(controller.findById(99L).getStatusCode().value()).isEqualTo(404);
    }

    @Test
    void createEnregistreLeProduit() {
        Product p = new Product("Ecran", 389);
        when(repository.save(p)).thenReturn(p);
        assertThat(controller.create(p).getName()).isEqualTo("Ecran");
        verify(repository).save(p);
    }

    @Test
    void deleteRetourne404SansSupprimerSiAbsent() {
        when(repository.existsById(5L)).thenReturn(false);
        assertThat(controller.delete(5L).getStatusCode().value()).isEqualTo(404);
        verify(repository, never()).deleteById(5L);
    }

    @Test
    void deleteRetourne204SiPresent() {
        when(repository.existsById(1L)).thenReturn(true);
        assertThat(controller.delete(1L).getStatusCode().value()).isEqualTo(204);
        verify(repository).deleteById(1L);
    }
}
