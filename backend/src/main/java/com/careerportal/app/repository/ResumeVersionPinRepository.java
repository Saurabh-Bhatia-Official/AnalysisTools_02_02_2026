package com.careerportal.app.repository;

import com.careerportal.app.model.ResumeVersionPin;
import java.util.List;
import java.util.Optional;
import org.springframework.data.jpa.repository.JpaRepository;

public interface ResumeVersionPinRepository extends JpaRepository<ResumeVersionPin, Long> {
    List<ResumeVersionPin> findByUserIdOrderByPinnedAtDescIdDesc(Long userId);
    Optional<ResumeVersionPin> findByUserIdAndResumeId(Long userId, Long resumeId);
    boolean existsByResumeId(Long resumeId);
}
