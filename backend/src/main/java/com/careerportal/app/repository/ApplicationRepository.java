
package com.careerportal.app.repository;

import com.careerportal.app.model.Application;
import com.careerportal.app.model.ApplicationStatus;

import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface ApplicationRepository
                extends JpaRepository<Application, Long> {

        List<Application> findByCandidateId(Long candidateId);

        boolean existsByCandidateIdAndJobId(
                        Long candidateId, Long jobId);

        Optional<Application> findByCandidateIdAndJobId(
                        Long candidateId, Long jobId);

        List<Application> findByCandidateIdAndJobIdIn(
                        Long candidateId, List<Long> jobIds);

        boolean existsByJobId(Long jobId);

        Optional<Application> findByIdAndCandidateId(
                        Long applicationId, Long candidateId);

        List<Application> findByJobCreatedById(Long adminId);

        boolean existsByCandidateIdAndJobCreatedById(
                        Long candidateId,
                        Long adminId);

        long countByCandidateId(Long candidateId);

        long countByJobCreatedById(Long adminId);

        long countByStatus(ApplicationStatus status);

        long countByCandidateIdAndStatus(
                        Long candidateId,
                        ApplicationStatus status);
}
