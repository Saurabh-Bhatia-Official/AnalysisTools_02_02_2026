
package com.careerportal.app.service;

import com.careerportal.app.dto.CandidateProfileResponse;
import com.careerportal.app.model.Role;
import com.careerportal.app.model.User;
import com.careerportal.app.model.Resume;
import com.careerportal.app.repository.ApplicationRepository;
import com.careerportal.app.repository.UserRepository;
import com.careerportal.app.repository.ResumeRepository;

import org.springframework.stereotype.Service;

import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.List;

@Service
public class CandidateProfileService {

    private final UserRepository userRepository;
    private final ApplicationRepository applicationRepository;
    private final ResumeRepository resumeRepository;

    public CandidateProfileService(
            UserRepository userRepository,
            ApplicationRepository applicationRepository,
            ResumeRepository resumeRepository) {

        this.userRepository = userRepository;
        this.applicationRepository = applicationRepository;
        this.resumeRepository = resumeRepository;
    }

    // Check whether logged-in user can access candidate profile
    private User getAuthorizedCandidate(
            Long candidateId, String email) {

        User loggedInUser = userRepository.findByEmail(email)
                .orElseThrow(() ->
                        new RuntimeException("User not found"));

        User candidate = userRepository.findById(candidateId)
                .orElseThrow(() ->
                        new RuntimeException("Candidate not found"));

        if (candidate.getRole() != Role.CANDIDATE) {
            throw new RuntimeException(
                    "Requested user is not a candidate");
        }

        if (loggedInUser.getRole() == Role.CANDIDATE) {

            if (!loggedInUser.getId().equals(candidateId)) {
                throw new RuntimeException(
                        "You cannot access another candidate's profile");
            }

        } else if (loggedInUser.getRole() == Role.ADMIN) {

            boolean isApplicant =
                    applicationRepository
                    .existsByCandidateIdAndJobCreatedById(
                            candidateId, loggedInUser.getId());

            if (!isApplicant) {
                throw new RuntimeException(
                        "You are not authorized to view this profile");
            }

        } else {
            throw new RuntimeException(
                    "You are not authorized to view this profile");
        }

        return candidate;
    }

    // Get candidate profile
    public CandidateProfileResponse getCandidateProfile(
            Long candidateId, String email) {

        User candidate = getAuthorizedCandidate(candidateId, email);

        return new CandidateProfileResponse(
                candidate.getId(),
                candidate.getName(),
                candidate.getEmail(),
                candidate.getCreatedAt()
        );
    }

    // Get candidate's resume list
    public List<Resume> getCandidateResumes(
            Long candidateId, String email) {

        User candidate = getAuthorizedCandidate(candidateId, email);

        return resumeRepository.findByUserIdOrderByUploadedAtDesc(
                candidate.getId());
    }

    // Get authorized candidate's resume file path
    public Path getCandidateResumeFilePath(
            Long candidateId, Long resumeId, String email) {

        User candidate = getAuthorizedCandidate(candidateId, email);

        Resume resume = resumeRepository
                .findByIdAndUserId(resumeId, candidate.getId())
                .orElseThrow(() ->
                        new RuntimeException("Resume not found"));

        Path filePath = Paths.get(resume.getFilePath())
                .toAbsolutePath()
                .normalize();

        return filePath;
    }
}
