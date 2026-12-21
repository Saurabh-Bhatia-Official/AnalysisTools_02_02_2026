package com.careerportal.app.repository;

import com.careerportal.app.model.ResumeBuilderDraftEntity;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

public interface ResumeBuilderDraftRepository
        extends JpaRepository<ResumeBuilderDraftEntity, Long> {

    Optional<ResumeBuilderDraftEntity> findByUserId(Long userId);
}
