
package com.careerportal.app.ai.repository;

import com.careerportal.app.ai.model.AIAPIKey;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface AIAPIKeyRepository
        extends JpaRepository<AIAPIKey, Long> {

    List<AIAPIKey> findAllByUser_Id(Long userId);

    Optional<AIAPIKey> findByIdAndUser_Id(
            Long id, Long userId);

    List<AIAPIKey> findAllByUser_IdAndActiveTrue(
            Long userId);
}
