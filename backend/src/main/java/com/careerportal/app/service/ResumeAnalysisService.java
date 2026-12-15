
package com.careerportal.app.service;

import com.careerportal.app.model.Resume;
import com.careerportal.app.repository.ResumeRepository;

import org.springframework.stereotype.Service;

import java.io.IOException;
import java.util.List;

@Service
public class ResumeAnalysisService {

    private final ResumeRepository resumeRepository;
    private final ResumeTextExtractionService textExtractionService;
    private final SkillExtractionService skillExtractionService;

    public ResumeAnalysisService(
            ResumeRepository resumeRepository,
            ResumeTextExtractionService textExtractionService,
            SkillExtractionService skillExtractionService) {

        this.resumeRepository = resumeRepository;
        this.textExtractionService = textExtractionService;
        this.skillExtractionService = skillExtractionService;
    }

    public ResumeAnalysisResult analyzeResume(
            Long resumeId, Long candidateId) throws IOException {

        Resume resume = resumeRepository
                .findByIdAndUserId(resumeId, candidateId)
                .orElseThrow(() ->
                        new RuntimeException("Resume not found."));

        String resumeText =
                textExtractionService.extractText(resume);

        List<String> skills =
                skillExtractionService.extractSkills(resumeText);

        return new ResumeAnalysisResult(
                resume.getId(),
                resume.getOriginalFileName(),
                skills
        );
    }

    public record ResumeAnalysisResult(
            Long resumeId,
            String fileName,
            List<String> skills
    ) {}
}
