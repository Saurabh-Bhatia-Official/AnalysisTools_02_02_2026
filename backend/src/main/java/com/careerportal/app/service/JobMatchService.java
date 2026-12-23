package com.careerportal.app.service;

import com.careerportal.app.dto.AdminApplicationResponse;
import com.careerportal.app.dto.ApplicationResponse;
import com.careerportal.app.dto.JobResponse;
import com.careerportal.app.dto.ResumeParsedData;
import com.careerportal.app.model.Application;
import com.careerportal.app.model.Job;
import com.careerportal.app.model.Resume;
import com.careerportal.app.repository.SavedJobRepository;
import com.careerportal.app.repository.ResumeRepository;
import com.careerportal.app.repository.CandidateProfileDetailsRepository;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.careerportal.app.dto.CandidateProfileData;
import com.fasterxml.jackson.core.JsonProcessingException;

import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.web.server.ResponseStatusException;

import java.io.IOException;
import java.util.List;

@Service
public class JobMatchService {

    private final ResumeRepository resumeRepository;
    private final SavedJobRepository savedJobRepository;
    private final ResumeParsingService resumeParsingService;
    private final CandidateProfileDetailsRepository profileRepository;
    private final ObjectMapper objectMapper;
    private final JobCompatibilityScorer compatibilityScorer;

    public JobMatchService(
            ResumeRepository resumeRepository,
            SavedJobRepository savedJobRepository,
            ResumeParsingService resumeParsingService,
            CandidateProfileDetailsRepository profileRepository,
            ObjectMapper objectMapper,
            JobCompatibilityScorer compatibilityScorer) {
        this.resumeRepository = resumeRepository;
        this.savedJobRepository = savedJobRepository;
        this.resumeParsingService = resumeParsingService;
        this.profileRepository = profileRepository;
        this.objectMapper = objectMapper;
        this.compatibilityScorer = compatibilityScorer;
    }

    public List<String> skillsForCandidate(Long candidateId, Long resumeId)
            throws IOException {
        Resume resume;
        if (resumeId == null) {
            resume = resumeRepository.findByUserIdOrderByUploadedAtDesc(candidateId)
                    .stream()
                    .findFirst()
                    .orElse(null);
            if (resume == null) {
                return List.of();
            }
        } else {
            resume = resumeRepository.findByIdAndUserId(resumeId, candidateId)
                    .orElseThrow(() -> new ResponseStatusException(
                            HttpStatus.NOT_FOUND, "Resume not found."));
        }

        java.util.LinkedHashSet<String> allSkills = new java.util.LinkedHashSet<>(parseSkills(resume, candidateId));
        allSkills.addAll(profile(candidateId).skills());
        return List.copyOf(allSkills);
    }

    public JobResponse toCandidateJob(
            Job job,
            Long candidateId,
            Long resumeId,
            boolean isApplied,
            com.careerportal.app.model.ApplicationStatus status)
            throws IOException {
        return toCandidateJob(job, candidateId, skillsForCandidate(candidateId, resumeId),
                false, isApplied, status);
    }

    public JobResponse toCandidateJob(Job job, Long candidateId, List<String> skills,
            boolean saved, boolean applied, com.careerportal.app.model.ApplicationStatus status) {
        return JobResponse.from(job, skills, saved, applied, status)
                .withMatchPercentage(compatibilityScorer.score(job, skills, profile(candidateId)));
    }

    public int matchScore(Job job, Long candidateId, List<String> skills) {
        return compatibilityScorer.score(job, skills, profile(candidateId));
    }

    public ApplicationResponse toCandidateApplication(Application application)
            throws IOException {
        Resume resume = findApplicationResume(application);
        List<String> skills = resume == null
                ? List.of()
                : parseSkills(resume, application.getCandidate().getId());
        boolean isSaved = savedJobRepository.existsByCandidateIdAndJobId(
                application.getCandidate().getId(),
                application.getJob().getId());
        JobResponse jobResponse = toCandidateJob(application.getJob(),
                application.getCandidate().getId(), skills, isSaved, true, application.getStatus());
        return ApplicationResponse.from(application, jobResponse);
    }

    public AdminApplicationResponse toAdminApplication(Application application)
            throws IOException {
        Resume resume = findApplicationResume(application);
        List<String> skills = resume == null
                ? List.of()
                : parseSkills(resume, application.getCandidate().getId());
        JobResponse jobResponse = toCandidateJob(application.getJob(),
                application.getCandidate().getId(), skills, false, true, application.getStatus());
        return AdminApplicationResponse.from(application, jobResponse);
    }

    public JobResponse toAdminJob(Job job) {
        return JobResponse.from(job, List.of(), false, null);
    }

    private Resume findApplicationResume(Application application) {
        Long resumeId = application.getResumeId();
        return resumeId == null
                ? null
                : resumeRepository.findByIdAndUserId(
                                resumeId, application.getCandidate().getId())
                        .orElse(null);
    }

    private List<String> parseSkills(Resume resume, Long candidateId)
            throws IOException {
        if (!resume.getUser().getId().equals(candidateId)) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Resume not found.");
        }

        ResumeParsedData parsedData =
                resumeParsingService.parseResume(resume.getId(), candidateId);
        return parsedData.getSkills() == null ? List.of() : parsedData.getSkills();
    }

    private CandidateProfileData profile(Long candidateId) {
        return profileRepository.findByUserId(candidateId)
                .map(details -> {
                    try {
                        return objectMapper.readValue(details.getProfileData(), CandidateProfileData.class);
                    } catch (JsonProcessingException ignored) {
                        return CandidateProfileData.empty();
                    }
                }).orElseGet(CandidateProfileData::empty);
    }
}
