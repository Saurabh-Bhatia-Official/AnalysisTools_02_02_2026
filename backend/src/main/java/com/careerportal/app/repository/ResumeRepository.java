
package com.careerportal.app.repository;

import com.careerportal.app.model.Resume;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

@Repository
public interface ResumeRepository extends JpaRepository<Resume, Long> {

    List<Resume> findByUserIdOrderByUploadedAtDesc(Long userId);

    Optional<Resume> findByIdAndUserId(Long id, Long userId);

    List<Resume> findByUserId(Long userId);

    long countByUserId(Long userId);

    boolean existsByUserIdAndDefaultResumeTrue(Long userId);
    Optional<Resume> findFirstByUserIdAndDefaultResumeTrueOrderByUploadedAtDesc(Long userId);
    Optional<Resume> findTopByUserIdOrderByVersionNumberDesc(Long userId);
    Optional<Resume> findTopByUserIdAndIdNotOrderByUploadedAtDesc(Long userId, Long excludedId);

    @Modifying
    @Query("update Resume r set r.defaultResume = false where r.user.id = :userId and r.defaultResume = true")
    int clearDefaultForUser(@Param("userId") Long userId);
}
