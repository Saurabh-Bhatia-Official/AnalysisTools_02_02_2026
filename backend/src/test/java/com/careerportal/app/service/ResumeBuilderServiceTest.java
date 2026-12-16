package com.careerportal.app.service;

import com.careerportal.app.dto.ResumeBuilderDraftDto;
import com.careerportal.app.dto.ResumeBuilderDraftDto.Project;
import com.careerportal.app.model.ResumeBuilderDraftEntity;
import com.careerportal.app.model.Role;
import com.careerportal.app.model.User;
import com.careerportal.app.repository.ResumeBuilderDraftRepository;
import com.careerportal.app.repository.UserRepository;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpStatus;
import org.springframework.web.server.ResponseStatusException;

import java.util.List;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertInstanceOf;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;
import static org.mockito.Mockito.times;

class ResumeBuilderServiceTest {

    private static final String EMAIL = "candidate@example.com";
    private static final Long CANDIDATE_ID = 7L;

    private ResumeBuilderDraftRepository draftRepository;
    private UserRepository userRepository;
    private ResumeBuilderPdfService pdfService;
    private ResumeBuilderService service;

    @BeforeEach
    void setUp() {
        draftRepository = mock(ResumeBuilderDraftRepository.class);
        userRepository = mock(UserRepository.class);
        pdfService = mock(ResumeBuilderPdfService.class);
        service = new ResumeBuilderService(
                draftRepository,
                userRepository,
                pdfService,
                new ObjectMapper());
    }

    @Test
    void retrievesAndUpdatesOnlyAuthenticatedCandidatesDraft() throws Exception {
        User candidate = candidate();
        when(userRepository.findByEmail(EMAIL)).thenReturn(Optional.of(candidate));
        when(draftRepository.findByUserId(CANDIDATE_ID))
                .thenReturn(Optional.empty());
        when(draftRepository.save(any(ResumeBuilderDraftEntity.class)))
                .thenAnswer(invocation -> invocation.getArgument(0));

        assertEquals(ResumeBuilderDraftDto.empty(), service.getDraft(EMAIL));
        ResumeBuilderDraftDto draft = draftWithProject();
        ResumeBuilderDraftDto saved = service.saveDraft(EMAIL, draft);

        var savedEntity = assertInstanceOf(
                ResumeBuilderDraftEntity.class,
                captureSavedEntity());
        assertEquals(candidate, savedEntity.getUser());
        assertEquals(draft, new ObjectMapper().readValue(
                savedEntity.getDraftData(), ResumeBuilderDraftDto.class));
        assertEquals(draft, saved);
        verify(draftRepository, times(2)).findByUserId(CANDIDATE_ID);
    }

    @Test
    void rejectsNonCandidateWithoutReadingOrWritingDraft() {
        User employer = candidate();
        employer.setRole(Role.ADMIN);
        when(userRepository.findByEmail(EMAIL)).thenReturn(Optional.of(employer));

        ResponseStatusException exception = assertThrows(
                ResponseStatusException.class,
                () -> service.getDraft(EMAIL));

        assertEquals(HttpStatus.FORBIDDEN, exception.getStatusCode());
        verifyNoInteractions(draftRepository);
    }

    @Test
    void generatesPdfFromSavedOwnerDraft() throws Exception {
        User candidate = candidate();
        ResumeBuilderDraftEntity entity = new ResumeBuilderDraftEntity();
        entity.setUser(candidate);
        entity.setDraftData(new ObjectMapper().writeValueAsString(draftWithProject()));
        when(userRepository.findByEmail(EMAIL)).thenReturn(Optional.of(candidate));
        when(draftRepository.findByUserId(CANDIDATE_ID))
                .thenReturn(Optional.of(entity));
        byte[] expected = {0x25, 0x50, 0x44, 0x46};
        when(pdfService.generatePdf(draftWithProject())).thenReturn(expected);

        assertEquals(expected.length, service.generatePdf(EMAIL).length);
        verify(pdfService).generatePdf(draftWithProject());
    }

    private ResumeBuilderDraftEntity captureSavedEntity() {
        org.mockito.ArgumentCaptor<ResumeBuilderDraftEntity> captor =
                org.mockito.ArgumentCaptor.forClass(ResumeBuilderDraftEntity.class);
        verify(draftRepository).save(captor.capture());
        return captor.getValue();
    }

    private User candidate() {
        User user = new User();
        user.setId(CANDIDATE_ID);
        user.setEmail(EMAIL);
        user.setName("Candidate");
        user.setRole(Role.CANDIDATE);
        return user;
    }

    private ResumeBuilderDraftDto draftWithProject() {
        return new ResumeBuilderDraftDto(
                "Jordan Candidate",
                "Platform Engineer",
                "jordan@example.com",
                "555-0101",
                "Remote",
                "Builds reliable services.",
                List.of("Java", "Kubernetes"),
                List.of(new ResumeBuilderDraftDto.Experience(
                        "Backend Engineer",
                        "Example Co",
                        "2022-2025",
                        "Built APIs.")),
                List.of(new ResumeBuilderDraftDto.Education(
                        "Computer Science",
                        "Example University",
                        "2018-2022",
                        "Honors")),
                List.of(new Project(
                        "Deployment Portal",
                        "Creator",
                        "2025",
                        "Automated service deployments.",
                        List.of("Java", "Docker"))));
    }
}
