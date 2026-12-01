package tn.esprit.devops;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;

import tn.esprit.devops.entity.Product;
import tn.esprit.devops.repository.ProductRepository;

@SpringBootTest
class BackendApplicationTests {

    @Autowired
    private ProductRepository repository;

    @Test
    void contextLoads() {
        assertThat(repository).isNotNull();
    }

    @Test
    void saveAndFindProduct() {
        Product saved = repository.save(new Product("Clavier", 45.5));

        assertThat(saved.getId()).isNotNull();
        assertThat(repository.findById(saved.getId()))
                .isPresent()
                .get()
                .extracting(Product::getName)
                .isEqualTo("Clavier");
    }
}
