package tn.esprit.devops.repository;

import org.springframework.data.jpa.repository.JpaRepository;
import tn.esprit.devops.entity.Product;

public interface ProductRepository extends JpaRepository<Product, Long> {
}
