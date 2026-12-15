
package com.careerportal.app.repository;

import com.careerportal.app.model.User;
import com.careerportal.app.model.Role;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

public interface UserRepository extends JpaRepository<User, Long> {

    Optional<User> findByEmail(String email);

    boolean existsByEmail(String email);

    boolean existsByRole(Role role);
    
    long countByRole(Role role);
}
