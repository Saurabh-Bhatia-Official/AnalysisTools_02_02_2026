package com.careerportal.app.service;

import com.careerportal.app.model.Resume;
import com.careerportal.app.model.User;
import com.careerportal.app.repository.ResumeRepository;
import com.careerportal.app.repository.UserRepository;
import com.careerportal.app.repository.ApplicationRepository;
import com.careerportal.app.ai.repository.AIResumeAnalysisRepository;

import java.nio.file.Files;
import java.nio.file.Path;
import java.util.Optional;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.io.TempDir;
import org.junit.jupiter.api.extension.ExtendWith;
import org.springframework.mock.web.MockMultipartFile;
import org.springframework.test.util.ReflectionTestUtils;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class ResumeServiceTest {

    @Mock
    private ResumeRepository resumeRepository;

    @Mock
    private UserRepository userRepository;

    @Mock
    private ApplicationRepository applicationRepository;

    @Mock
    private AIResumeAnalysisRepository analysisRepository;

    @InjectMocks
    private ResumeService resumeService;

    @TempDir
    private Path tempDir;

    private User user;

    @BeforeEach
    void configureUploadDirectory() {
        ReflectionTestUtils.setField(resumeService, "uploadDir", tempDir.toString());
        user = new User();
        user.setId(7L);
    }

    @Test
    void uploadAcceptsAFileAtTheFiveMiBLimit() throws Exception {
        byte[] fileBytes = new byte[5 * 1024 * 1024];
        MockMultipartFile file = new MockMultipartFile(
                "file", "candidate.pdf", "application/pdf", fileBytes);
        when(userRepository.findByIdForUpdate(7L)).thenReturn(Optional.of(user));
        when(resumeRepository.findTopByUserIdOrderByVersionNumberDesc(7L)).thenReturn(Optional.empty());
        when(resumeRepository.existsByUserIdAndDefaultResumeTrue(7L)).thenReturn(false);
        when(resumeRepository.save(any(Resume.class)))
                .thenAnswer(invocation -> invocation.getArgument(0));

        Resume saved = resumeService.uploadResume(7L, file);

        assertEquals((long) fileBytes.length, saved.getFileSize());
        assertEquals(fileBytes.length, Files.size(Path.of(saved.getFilePath())));
    }

    @Test
    void uploadRejectsFilesLargerThanFiveMiBBeforeWriting() {
        MockMultipartFile file = new MockMultipartFile(
                "file",
                "candidate.pdf",
                "application/pdf",
                new byte[(5 * 1024 * 1024) + 1]);

        IllegalArgumentException error = assertThrows(
                IllegalArgumentException.class,
                () -> resumeService.uploadResume(7L, file));

        assertEquals("File size must not exceed 5 MB.", error.getMessage());
        verifyNoInteractions(userRepository, resumeRepository);
    }

    @Test
    void replaceCreatesAnImmutableVersionAndPreservesThePreviousFile() throws Exception {
        Path oldFile = tempDir.resolve("old-resume.pdf");
        Files.write(oldFile, new byte[] {1, 2, 3});
        Resume existing = new Resume();
        ReflectionTestUtils.setField(existing, "id", 41L);
        existing.setOriginalFileName("old-resume.pdf");
        existing.setStoredFileName("old-resume.pdf");
        existing.setFilePath(oldFile.toString());
        existing.setFileSize(3L);
        existing.setVersionNumber(1);
        existing.setDefaultResume(true);
        existing.setUser(user);
        when(userRepository.findByIdForUpdate(7L)).thenReturn(Optional.of(user));
        when(resumeRepository.findTopByUserIdOrderByVersionNumberDesc(7L))
                .thenReturn(Optional.of(existing));
        when(resumeRepository.clearDefaultForUser(7L)).thenReturn(1);
        when(resumeRepository.findByIdAndUserId(41L, 7L))
                .thenReturn(Optional.of(existing));
        when(resumeRepository.save(any(Resume.class)))
                .thenAnswer(invocation -> invocation.getArgument(0));

        Resume saved = resumeService.replaceResume(
                41L,
                7L,
                new MockMultipartFile(
                        "file",
                        "replacement.docx",
                        "application/vnd.openxmlformats-officedocument.wordprocessingml.document",
                        new byte[] {4, 5, 6, 7}));

        assertEquals(2, saved.getVersionNumber());
        assertEquals(41L, saved.getSupersedesResumeId());
        assertTrue(saved.isDefaultResume());
        assertEquals("replacement.docx", saved.getOriginalFileName());
        assertEquals(4L, saved.getFileSize());
        assertTrue(Files.exists(Path.of(saved.getFilePath())));
        assertTrue(Files.exists(oldFile));
        verify(resumeRepository).save(any(Resume.class));
    }
}
