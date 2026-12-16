package com.careerportal.app.service;

import com.careerportal.app.dto.ResumeBuilderDraftDto;
import com.careerportal.app.model.ResumeBuilderDraftEntity;
import com.careerportal.app.model.Role;
import com.careerportal.app.model.User;
import com.careerportal.app.repository.ResumeBuilderDraftRepository;
import com.careerportal.app.repository.UserRepository;
import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.io.IOException;

@Service
public class ResumeBuilderService {

    private final ResumeBuilderDraftRepository draftRepository;
    private final UserRepository userRepository;
    private final ResumeBuilderPdfService pdfService;
    private final ObjectMapper objectMapper;

    public ResumeBuilderService(
            ResumeBuilderDraftRepository draftRepository,
            UserRepository userRepository,
            ResumeBuilderPdfService pdfService,
            ObjectMapper objectMapper) {
        this.draftRepository = draftRepository;
        this.userRepository = userRepository;
        this.pdfService = pdfService;
        this.objectMapper = objectMapper;
    }

    @Transactional(readOnly = true)
    public ResumeBuilderDraftDto getDraft(String email) {
        User candidate = getCandidate(email);
        return draftRepository.findByUserId(candidate.getId())
                .map(this::readDraft)
                .orElseGet(ResumeBuilderDraftDto::empty);
    }

    @Transactional
    public ResumeBuilderDraftDto saveDraft(
            String email,
            ResumeBuilderDraftDto draft) {
        User candidate = getCandidate(email);
        String serializedDraft = writeDraft(draft);
        ResumeBuilderDraftEntity entity = draftRepository
                .findByUserId(candidate.getId())
                .orElseGet(() -> {
                    ResumeBuilderDraftEntity created =
                            new ResumeBuilderDraftEntity();
                    created.setUser(candidate);
                    return created;
                });
        entity.setDraftData(serializedDraft);
        draftRepository.save(entity);
        return draft;
    }

    @Transactional(readOnly = true)
    public byte[] generatePdf(String email) throws IOException {
        ResumeBuilderDraftDto draft = getDraft(email);
        if (draft.isEmpty()) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "Add resume details before downloading a PDF.");
        }
        return pdfService.generatePdf(draft);
    }

    private User getCandidate(String email) {
        User candidate = userRepository.findByEmail(email)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND, "Candidate not found."));
        if (candidate.getRole() != Role.CANDIDATE) {
            throw new ResponseStatusException(
                    HttpStatus.FORBIDDEN,
                    "Only candidates can access the resume builder.");
        }
        return candidate;
    }

    private ResumeBuilderDraftDto readDraft(ResumeBuilderDraftEntity entity) {
        try {
            return objectMapper.readValue(
                    entity.getDraftData(), ResumeBuilderDraftDto.class);
        } catch (JsonProcessingException exception) {
            throw new ResponseStatusException(
                    HttpStatus.INTERNAL_SERVER_ERROR,
                    "Stored resume builder data is invalid.",
                    exception);
        }
    }

    private String writeDraft(ResumeBuilderDraftDto draft) {
        try {
            return objectMapper.writeValueAsString(draft);
        } catch (JsonProcessingException exception) {
            throw new IllegalStateException(
                    "Resume builder data could not be saved.",
                    exception);
        }
    }
}
