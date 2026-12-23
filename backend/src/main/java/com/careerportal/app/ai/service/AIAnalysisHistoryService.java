package com.careerportal.app.ai.service;

import com.careerportal.app.ai.dto.AIAnalysisHistoryResponse;
import com.careerportal.app.ai.dto.AIAnalysisResponse;
import com.careerportal.app.ai.dto.AIResumeAnalysisRequest;
import com.careerportal.app.ai.model.AIResumeAnalysisRecord;
import com.careerportal.app.ai.repository.AIResumeAnalysisRepository;
import com.careerportal.app.model.Resume;
import com.careerportal.app.model.User;
import com.careerportal.app.repository.ResumeRepository;
import com.careerportal.app.repository.UserRepository;
import com.careerportal.app.repository.JobRepository;
import com.careerportal.app.model.Job;
import com.careerportal.app.service.ResumeTextExtractionService;
import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.io.IOException;
import java.util.List;

@Service
public class AIAnalysisHistoryService {

    private final AIProviderSelectionService providerSelectionService;
    private final AIResumeAnalysisRepository analysisRepository;
    private final UserRepository userRepository;
    private final ResumeRepository resumeRepository;
    private final AIAnalysisPdfService pdfService;
    private final ObjectMapper objectMapper;
    private final JobRepository jobRepository;
    private final ResumeTextExtractionService textExtractionService;
    private final LocalAtsScoringService localAtsScoringService;
    private final boolean localFallbackEnabled;

    @Autowired
    public AIAnalysisHistoryService(
            AIProviderSelectionService providerSelectionService,
            AIResumeAnalysisRepository analysisRepository,
            UserRepository userRepository,
            ResumeRepository resumeRepository,
            AIAnalysisPdfService pdfService,
            ObjectMapper objectMapper,
            JobRepository jobRepository,
            ResumeTextExtractionService textExtractionService,
            LocalAtsScoringService localAtsScoringService,
            @Value("${app.ai.local-fallback-enabled:true}") boolean localFallbackEnabled) {
        this.providerSelectionService = providerSelectionService;
        this.analysisRepository = analysisRepository;
        this.userRepository = userRepository;
        this.resumeRepository = resumeRepository;
        this.pdfService = pdfService;
        this.objectMapper = objectMapper;
        this.jobRepository = jobRepository;
        this.textExtractionService = textExtractionService;
        this.localAtsScoringService = localAtsScoringService;
        this.localFallbackEnabled = localFallbackEnabled;
    }

    public AIAnalysisHistoryService(AIProviderSelectionService providerSelectionService,
            AIResumeAnalysisRepository analysisRepository, UserRepository userRepository,
            ResumeRepository resumeRepository, AIAnalysisPdfService pdfService,
            ObjectMapper objectMapper) {
        this(providerSelectionService, analysisRepository, userRepository, resumeRepository,
                pdfService, objectMapper, null, null, null, false);
    }

    public AIAnalysisHistoryResponse analyzeResume(
            String email,
            AIResumeAnalysisRequest request) {
        User user = getUser(email);
        Resume resume = resumeRepository
                .findByIdAndUserId(request.getResumeId(), user.getId())
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND, "Resume not found"));

        if (request.getJobId() != null) {
            if (jobRepository == null) {
                throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Job analysis is unavailable.");
            }
            Job job = jobRepository.findEligiblePublishedById(request.getJobId(),
                            java.time.LocalDateTime.now())
                    .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Job not found."));
            request.setJobDescription(job.getDescription());
        }
        AIAnalysisResponse generated;
        String normalizedResult;
        try {
            generated = providerSelectionService.analyzeResume(email, request);
            normalizedResult = normalizeResult(generated.getResult());
        } catch (ResponseStatusException exception) {
            if (!localFallbackEnabled || !exception.getStatusCode().is5xxServerError()) throw exception;
            generated = localFallback(resume, request);
            normalizedResult = normalizeResult(generated.getResult());
        }

        AIResumeAnalysisRecord record = new AIResumeAnalysisRecord();
        record.setUser(user);
        record.setResumeId(resume.getId());
        record.setJobId(request.getJobId());
        record.setResumeFileName(resume.getOriginalFileName());
        record.setProvider(generated.getProvider());
        record.setModel(generated.getModel());
        record.setResult(normalizedResult);

        return toResponse(analysisRepository.save(record));
    }

    private AIAnalysisResponse localFallback(Resume resume, AIResumeAnalysisRequest request) {
        if (textExtractionService == null || localAtsScoringService == null) {
            throw new ResponseStatusException(HttpStatus.BAD_GATEWAY,
                    "AI provider failed and local analysis is unavailable.");
        }
        try {
            return localAtsScoringService.analyze(textExtractionService.extractText(resume),
                    request.getJobDescription(), request.getJobId() == null ? null
                            : jobRepository.findById(request.getJobId()).map(Job::getTitle).orElse(null),
                    request.getAnalysisType());
        } catch (IOException exception) {
            throw new ResponseStatusException(HttpStatus.BAD_GATEWAY,
                    "AI provider failed and the local resume analysis could not read the document.");
        }
    }

    @Transactional(readOnly = true)
    public List<AIAnalysisHistoryResponse> getHistory(String email) {
        User user = getUser(email);
        return analysisRepository
                .findAllByUser_IdOrderByAnalyzedAtDesc(user.getId())
                .stream()
                .map(this::toResponse)
                .toList();
    }

    @Transactional(readOnly = true)
    public AIAnalysisHistoryResponse getAnalysis(String email, Long id) {
        User user = getUser(email);
        return analysisRepository.findByIdAndUser_Id(id, user.getId())
                .map(this::toResponse)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND, "Analysis not found"));
    }

    @Transactional(readOnly = true)
    public byte[] downloadPdf(String email, Long id) throws IOException {
        AIAnalysisHistoryResponse analysis = getAnalysis(email, id);
        return pdfService.generatePdf(new AIAnalysisResponse(
                analysis.provider(), analysis.model(), analysis.result()));
    }

    private User getUser(String email) {
        return userRepository.findByEmail(email)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND, "User not found"));
    }

    private AIAnalysisHistoryResponse toResponse(
            AIResumeAnalysisRecord record) {
        return new AIAnalysisHistoryResponse(
                record.getId(),
                record.getResumeId(),
                record.getJobId(),
                record.getResumeFileName(),
                record.getAnalyzedAt(),
                record.getProvider(),
                record.getModel(),
                record.getResult());
    }

    private String normalizeResult(String result) {
        if (result == null || result.isBlank()) {
            throw invalidProviderResult();
        }

        String json = result.trim();
        if (json.startsWith("```")) {
            int firstLineEnd = json.indexOf('\n');
            if (firstLineEnd < 0) {
                throw invalidProviderResult();
            }
            json = json.substring(firstLineEnd + 1).trim();
            if (json.endsWith("```")) {
                json = json.substring(0, json.length() - 3).trim();
            }
        }

        try {
            JsonNode resultNode = objectMapper.readTree(json);
            if (resultNode == null || !resultNode.isObject()) {
                throw invalidProviderResult();
            }
            JsonNode score = resultNode.get("atsScore");
            if (score == null || score.isNull()) {
                throw invalidProviderResult();
            }
            double scoreValue;
            try {
                scoreValue = score.isNumber()
                        ? score.doubleValue()
                        : Double.parseDouble(score.asText());
            } catch (NumberFormatException exception) {
                throw invalidProviderResult();
            }
            if (!Double.isFinite(scoreValue)
                    || scoreValue < 0 || scoreValue > 100) {
                throw invalidProviderResult();
            }
            for (String field : List.of(
                    "strengths", "weaknesses", "missingSkills", "suggestions")) {
                if (!resultNode.path(field).isArray()) {
                    throw invalidProviderResult();
                }
            }
            if (!resultNode.path("scoreExplanation").isTextual()
                    || !resultNode.path("summary").isTextual()) {
                throw invalidProviderResult();
            }
            return objectMapper.writeValueAsString(resultNode);
        } catch (JsonProcessingException exception) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_GATEWAY,
                    "AI provider returned an invalid analysis response",
                    exception);
        }
    }

    private ResponseStatusException invalidProviderResult() {
        return new ResponseStatusException(
                HttpStatus.BAD_GATEWAY,
                "AI provider returned an invalid analysis response");
    }
}
