package com.careerportal.app.repository;

import com.careerportal.app.model.CandidateProfileDetails;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

public interface CandidateProfileDetailsRepository
        extends JpaRepository<CandidateProfileDetails, Long> {

    Optional<CandidateProfileDetails> findByUserId(Long userId);
}
