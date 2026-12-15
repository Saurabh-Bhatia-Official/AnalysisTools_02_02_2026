
package com.careerportal.app.ai.service;

import com.careerportal.app.ai.dto.AIAnalysisResponse;
import com.careerportal.app.ai.dto.GenerateInterviewRequest;

import com.careerportal.app.model.Job;
import com.careerportal.app.model.JobStatus;
import com.careerportal.app.model.Role;
import com.careerportal.app.model.User;

import com.careerportal.app.repository.JobRepository;
import com.careerportal.app.repository.UserRepository;
import com.careerportal.app.service.ResumeParsingService;

import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.web.server.ResponseStatusException;

import java.io.IOException;
import java.util.Locale;
import java.util.Set;

@Service
public class InterviewPreparationService {

    private final AIProviderSelectionService providerSelectionService;
    private final ResumeParsingService resumeParsingService;
    private final JobRepository jobRepository;
    private final UserRepository userRepository;

    public InterviewPreparationService(
            AIProviderSelectionService providerSelectionService,
            ResumeParsingService resumeParsingService,
            JobRepository jobRepository,
            UserRepository userRepository) {

        this.providerSelectionService = providerSelectionService;
        this.resumeParsingService = resumeParsingService;
        this.jobRepository = jobRepository;
        this.userRepository = userRepository;
    }

    public AIAnalysisResponse generateQuestions(
            String email,
            GenerateInterviewRequest request) {

        User candidate = userRepository.findByEmail(email)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND, "Candidate not found"));

        if (candidate.getRole() != Role.CANDIDATE) {
            throw new ResponseStatusException(
                    HttpStatus.FORBIDDEN,
                    "Only candidates can generate interview questions");
        }

        Job job = jobRepository.findById(request.getJobId())
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND, "Job not found"));

        if (job.getStatus() != JobStatus.PUBLISHED) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "Interview preparation is available for published jobs only");
        }

        if (request.getInterviewType() == null) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "Interview type is required");
        }

        String interviewType = request.getInterviewType()
                .trim().toUpperCase(Locale.ROOT);

        Set<String> allowedTypes = Set.of(
                "TECHNICAL", "HR", "MIXED");

        if (!allowedTypes.contains(interviewType)) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "Interview type must be TECHNICAL, HR or MIXED");
        }

        int numberOfQuestions = request.getNumberOfQuestions();

        if (numberOfQuestions < 1 || numberOfQuestions > 20) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "Number of questions must be between 1 and 20");
        }

        String resumeText;

        try {
            resumeText = resumeParsingService.extractResumeText(
                    request.getResumeId(),
                    candidate.getId());

        } catch (IOException exception) {
            throw new ResponseStatusException(
                    HttpStatus.INTERNAL_SERVER_ERROR,
                    "Unable to read candidate resume");
        }

        if (resumeText == null || resumeText.isBlank()) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "Resume contains no readable text");
        }

        String prompt = buildInterviewPrompt(
                resumeText,
                job,
                interviewType,
                numberOfQuestions);

        return providerSelectionService.generateAnalysis(
                email,
                request.getProvider(),
                request.getApiKeyId(),
                request.getModel(),
                prompt
        );
    }

    private String buildInterviewPrompt(
            String resumeText,
            Job job,
            String interviewType,
            int numberOfQuestions) {

        return """
                You are an expert technical and HR interviewer.

                Generate interview preparation questions based on
                the candidate resume and job description.

                INTERVIEW TYPE: %s
                NUMBER OF QUESTIONS: %d
                JOB TITLE: %s

                JOB DESCRIPTION:
                %s

                REQUIRED SKILLS:
                %s

                CANDIDATE RESUME:
                %s

                INSTRUCTIONS:
                1. Generate relevant interview questions.
                2. Use actual candidate resume information.
                3. Include technical questions when TECHNICAL or MIXED.
                4. Include HR questions when HR or MIXED.
                5. Provide sample answers for every question.
                6. Never invent candidate experience.
                7. Return valid JSON only.
                8. Do not use Markdown code fences.

                Return JSON:

                {
                  "interviewType": "%s",
                  "jobTitle": "%s",
                  "questions": [
                    {
                      "question": "",
                      "category": "",
                      "sampleAnswer": ""
                    }
                  ]
                }
                """.formatted(
                interviewType,
                numberOfQuestions,
                job.getTitle(),
                job.getDescription(),
                job.getRequiredSkills(),
                resumeText,
                interviewType,
                job.getTitle());
    }
}
