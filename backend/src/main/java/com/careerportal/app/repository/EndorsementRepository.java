package com.careerportal.app.repository;

import com.careerportal.app.model.Endorsement;
import java.util.List;
import java.util.Optional;
import org.springframework.data.jpa.repository.JpaRepository;

public interface EndorsementRepository extends JpaRepository<Endorsement, Long> {
    List<Endorsement> findByCandidateIdOrderByCreatedAtDescIdDesc(Long candidateId);
    List<Endorsement> findByAuthorIdOrderByCreatedAtDescIdDesc(Long authorId);
    Optional<Endorsement> findByIdAndAuthorId(Long id, Long authorId);
}
