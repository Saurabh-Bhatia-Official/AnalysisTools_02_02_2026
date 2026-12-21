
package com.careerportal.app.service;

import com.careerportal.app.dto.CandidateProfileResponse;
import com.careerportal.app.dto.CandidateProfileData;
import com.careerportal.app.dto.CandidateProfileDetailsResponse;
import com.careerportal.app.dto.CandidateProfileUpdateRequest;
import com.careerportal.app.model.Role;
import com.careerportal.app.model.User;
import com.careerportal.app.model.Resume;
import com.careerportal.app.model.CandidateProfileDetails;
import com.careerportal.app.repository.ApplicationRepository;
import com.careerportal.app.repository.CandidateProfileDetailsRepository;
import com.careerportal.app.repository.UserRepository;
import com.careerportal.app.repository.ResumeRepository;
import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.ObjectMapper;

import org.springframework.stereotype.Service;
import org.springframework.http.HttpStatus;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.List;
import java.util.Objects;

@Service
public class CandidateProfileService {

    private final UserRepository userRepository;
    private final ApplicationRepository applicationRepository;
    private final ResumeRepository resumeRepository;
    private final CandidateProfileDetailsRepository profileDetailsRepository;
    private final ObjectMapper objectMapper;

    public CandidateProfileService(
            UserRepository userRepository,
            ApplicationRepository applicationRepository,
            ResumeRepository resumeRepository,
            CandidateProfileDetailsRepository profileDetailsRepository,
            ObjectMapper objectMapper) {

        this.userRepository = userRepository;
        this.applicationRepository = applicationRepository;
        this.resumeRepository = resumeRepository;
        this.profileDetailsRepository = profileDetailsRepository;
        this.objectMapper = objectMapper;
    }

    @Transactional(readOnly = true)
    public CandidateProfileDetailsResponse getMyCandidateProfile(String email) {
        User candidate = getAuthenticatedCandidate(email);
        CandidateProfileData profileData = profileDetailsRepository
                .findByUserId(candidate.getId())
                .map(details -> readProfileData(details.getProfileData()))
                .orElseGet(CandidateProfileData::empty);
        return toProfileResponse(candidate, profileData);
    }

    @Transactional
    public CandidateProfileDetailsResponse updateMyCandidateProfile(
            String email,
            CandidateProfileUpdateRequest request) {
        User candidate = getAuthenticatedCandidate(email);
        candidate.setName(request.fullName().trim());
        User savedCandidate = userRepository.save(candidate);

        CandidateProfileData profileData = normalizeProfileData(
                request.toProfileData());
        CandidateProfileDetails details = profileDetailsRepository
                .findByUserId(savedCandidate.getId())
                .orElseGet(() -> {
                    CandidateProfileDetails created =
                            new CandidateProfileDetails();
                    created.setUser(savedCandidate);
                    return created;
                });
        details.setProfileData(writeProfileData(profileData));
        profileDetailsRepository.save(details);

        return toProfileResponse(savedCandidate, profileData);
    }

    private User getAuthenticatedCandidate(String email) {
        User candidate = userRepository.findByEmail(email)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND, "Candidate not found."));
        if (candidate.getRole() != Role.CANDIDATE) {
            throw new ResponseStatusException(
                    HttpStatus.FORBIDDEN,
                    "Only candidates can access this profile.");
        }
        return candidate;
    }

    private CandidateProfileDetailsResponse toProfileResponse(
            User candidate,
            CandidateProfileData profileData) {
        return new CandidateProfileDetailsResponse(
                candidate.getId(),
                candidate.getName(),
                candidate.getEmail(),
                candidate.getRole().name(),
                profileData.avatarUrl(),
                profileData.headline(),
                profileData.phone(),
                profileData.location(),
                profileData.jobPreferences(),
                profileData.skills(),
                profileData.experiences(),
                profileData.education(),
                candidate.getCreatedAt());
    }

    private CandidateProfileData readProfileData(String json) {
        if (json == null || json.isBlank()) {
            return CandidateProfileData.empty();
        }
        try {
            return objectMapper.readValue(json, CandidateProfileData.class);
        } catch (JsonProcessingException exception) {
            throw new ResponseStatusException(
                    HttpStatus.INTERNAL_SERVER_ERROR,
                    "Stored candidate profile data is invalid.",
                    exception);
        }
    }

    private String writeProfileData(CandidateProfileData profileData) {
        try {
            return objectMapper.writeValueAsString(profileData);
        } catch (JsonProcessingException exception) {
            throw new IllegalStateException(
                    "Candidate profile data could not be saved.",
                    exception);
        }
    }

    private CandidateProfileData normalizeProfileData(
            CandidateProfileData profileData) {
        CandidateProfileData.JobPreferences preferences =
                profileData.jobPreferences();
        return new CandidateProfileData(
                normalizeNullable(profileData.avatarUrl()),
                normalizeNullable(profileData.headline()),
                normalizeNullable(profileData.phone()),
                normalizeNullable(profileData.location()),
                new CandidateProfileData.JobPreferences(
                        normalizeList(preferences.targetRoles()),
                        normalizeList(preferences.preferredLocations()),
                        normalizeList(preferences.jobTypes()),
                        preferences.remoteOnly(),
                        normalizeNullable(preferences.minSalary())),
                normalizeList(profileData.skills()),
                profileData.experiences().stream()
                        .filter(Objects::nonNull)
                        .toList(),
                profileData.education().stream()
                        .filter(Objects::nonNull)
                        .toList());
    }

    private List<String> normalizeList(List<String> values) {
        return values.stream()
                .filter(Objects::nonNull)
                .map(String::trim)
                .filter(value -> !value.isEmpty())
                .toList();
    }

    private String normalizeNullable(String value) {
        if (value == null || value.isBlank()) {
            return null;
        }
        return value.trim();
    }

    // Check whether logged-in user can access candidate profile
    private User getAuthorizedCandidate(
            Long candidateId, String email) {

        User loggedInUser = userRepository.findByEmail(email)
                .orElseThrow(() ->
                        new ResponseStatusException(
                                HttpStatus.NOT_FOUND,
                                "Authenticated user not found."));

        User candidate = userRepository.findById(candidateId)
                .orElseThrow(() ->
                        new ResponseStatusException(
                                HttpStatus.NOT_FOUND,
                                "Candidate not found."));

        if (candidate.getRole() != Role.CANDIDATE) {
            throw new ResponseStatusException(
                    HttpStatus.NOT_FOUND,
                    "Candidate not found.");
        }

        if (loggedInUser.getRole() == Role.CANDIDATE) {

            if (!loggedInUser.getId().equals(candidateId)) {
                throw new ResponseStatusException(
                        HttpStatus.FORBIDDEN,
                        "You cannot access another candidate's profile.");
            }

        } else if (loggedInUser.getRole() == Role.ADMIN) {

            boolean isApplicant =
                    applicationRepository
                    .existsByCandidateIdAndJobCreatedById(
                            candidateId, loggedInUser.getId());

            if (!isApplicant) {
                throw new ResponseStatusException(
                        HttpStatus.FORBIDDEN,
                        "You are not authorized to view this profile.");
            }

        } else {
            throw new ResponseStatusException(
                    HttpStatus.FORBIDDEN,
                    "You are not authorized to view this profile.");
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
                        new ResponseStatusException(
                                HttpStatus.NOT_FOUND,
                                "Resume not found."));

        Path filePath = Paths.get(resume.getFilePath())
                .toAbsolutePath()
                .normalize();

        return filePath;
    }
}
