package com.careerportal.app.repository;

import com.careerportal.app.model.RecruiterProfileDetails;
import java.util.Optional;
import org.springframework.data.jpa.repository.JpaRepository;

public interface RecruiterProfileRepository extends JpaRepository<RecruiterProfileDetails, Long> {
    Optional<RecruiterProfileDetails> findByUserId(Long userId);
}
