package com.careerportal.app.service;

import com.careerportal.app.dto.CandidateProfileData;
import com.careerportal.app.dto.CandidateProfileDetailsResponse;
import com.careerportal.app.dto.CandidateProfileUpdateRequest;
import com.careerportal.app.model.CandidateProfileDetails;
import com.careerportal.app.model.Role;
import com.careerportal.app.model.User;
import com.careerportal.app.repository.ApplicationRepository;
import com.careerportal.app.repository.CandidateProfileDetailsRepository;
import com.careerportal.app.repository.ResumeRepository;
import com.careerportal.app.repository.UserRepository;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.springframework.http.HttpStatus;
import org.springframework.test.util.ReflectionTestUtils;
import org.springframework.web.server.ResponseStatusException;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class CandidateProfileServiceTest {

    private static final String EMAIL = "candidate@example.com";

    @Mock
    private UserRepository userRepository;

    @Mock
    private ApplicationRepository applicationRepository;

    @Mock
    private ResumeRepository resumeRepository;

    @Mock
    private CandidateProfileDetailsRepository profileDetailsRepository;

    private CandidateProfileService service;
    private User candidate;

    @BeforeEach
    void setUp() {
        service = new CandidateProfileService(
                userRepository,
                applicationRepository,
                resumeRepository,
                profileDetailsRepository,
                new ObjectMapper());
        candidate = new User();
        candidate.setId(8L);
        candidate.setName("Alex Candidate");
        candidate.setEmail(EMAIL);
        candidate.setRole(Role.CANDIDATE);
        ReflectionTestUtils.setField(
                candidate, "createdAt", LocalDateTime.parse("2026-01-01T10:00:00"));
    }

    @Test
    void loadsProfileOnlyForTheAuthenticatedCandidate() {
        when(userRepository.findByEmail(EMAIL)).thenReturn(Optional.of(candidate));
        when(profileDetailsRepository.findByUserId(8L))
                .thenReturn(Optional.empty());

        CandidateProfileDetailsResponse response =
                service.getMyCandidateProfile(EMAIL);

        assertEquals(8L, response.id());
        assertEquals("Alex Candidate", response.fullName());
        assertEquals(EMAIL, response.email());
        assertEquals(Role.CANDIDATE.name(), response.role());
        assertEquals(List.of(), response.skills());
        verify(profileDetailsRepository).findByUserId(8L);
    }

    @Test
    void savesMutableProfileFieldsWithoutAcceptingAnOwnerId() {
        when(userRepository.findByEmail(EMAIL)).thenReturn(Optional.of(candidate));
        when(userRepository.save(candidate)).thenReturn(candidate);
        when(profileDetailsRepository.findByUserId(8L))
                .thenReturn(Optional.empty());
        when(profileDetailsRepository.save(any(CandidateProfileDetails.class)))
                .thenAnswer(invocation -> invocation.getArgument(0));
        CandidateProfileUpdateRequest request = new CandidateProfileUpdateRequest(
                "  Alex Updated  ",
                null,
                " Backend Developer ",
                "555-0100",
                "Remote",
                new CandidateProfileData.JobPreferences(
                        List.of("Backend Engineer"),
                        List.of("Remote"),
                        List.of("FULL_TIME"),
                        true,
                        null),
                List.of("Java", "Spring"),
                List.of(new CandidateProfileData.Experience(
                        "Developer", "Example Inc", "2022 - Present", "")),
                List.of(new CandidateProfileData.Education(
                        "BSc", "Example University", "2018 - 2022", "A")));

        CandidateProfileDetailsResponse response =
                service.updateMyCandidateProfile(EMAIL, request);

        assertEquals("Alex Updated", candidate.getName());
        assertEquals("Backend Developer", response.headline());
        assertEquals(List.of("Java", "Spring"), response.skills());
        assertEquals("Backend Engineer", response.jobPreferences().targetRoles().get(0));
        verify(userRepository).findByEmail(EMAIL);
        verify(profileDetailsRepository).findByUserId(8L);
        verify(profileDetailsRepository).save(any(CandidateProfileDetails.class));
    }

    @Test
    void rejectsNonCandidateProfileAccess() {
        User admin = new User();
        admin.setEmail("admin@example.com");
        admin.setRole(Role.ADMIN);
        when(userRepository.findByEmail(admin.getEmail()))
                .thenReturn(Optional.of(admin));

        ResponseStatusException exception = assertThrows(
                ResponseStatusException.class,
                () -> service.getMyCandidateProfile(admin.getEmail()));

        assertEquals(HttpStatus.FORBIDDEN, exception.getStatusCode());
        verify(profileDetailsRepository, never()).findByUserId(any());
    }

    @Test
    void candidateCannotReadAnotherCandidatesProfile() {
        User otherCandidate = new User();
        otherCandidate.setId(9L);
        otherCandidate.setRole(Role.CANDIDATE);
        when(userRepository.findByEmail(EMAIL)).thenReturn(Optional.of(candidate));
        when(userRepository.findById(9L)).thenReturn(Optional.of(otherCandidate));

        ResponseStatusException exception = assertThrows(
                ResponseStatusException.class,
                () -> service.getCandidateProfile(9L, EMAIL));

        assertEquals(HttpStatus.FORBIDDEN, exception.getStatusCode());
    }

    @Test
    void reportsMissingCandidateAndResumeAsNotFound() {
        when(userRepository.findByEmail(EMAIL)).thenReturn(Optional.of(candidate));
        when(userRepository.findById(404L)).thenReturn(Optional.empty());

        ResponseStatusException missingCandidate = assertThrows(
                ResponseStatusException.class,
                () -> service.getCandidateProfile(404L, EMAIL));
        assertEquals(HttpStatus.NOT_FOUND, missingCandidate.getStatusCode());

        when(userRepository.findById(8L)).thenReturn(Optional.of(candidate));
        when(resumeRepository.findByIdAndUserId(404L, candidate.getId()))
                .thenReturn(Optional.empty());
        ResponseStatusException missingResume = assertThrows(
                ResponseStatusException.class,
                () -> service.getCandidateResumeFilePath(8L, 404L, EMAIL));
        assertEquals(HttpStatus.NOT_FOUND, missingResume.getStatusCode());
    }
}
