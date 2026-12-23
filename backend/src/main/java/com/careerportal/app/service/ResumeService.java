
package com.careerportal.app.service;

import com.careerportal.app.dto.ResumeTextPreviewResponse;
import com.careerportal.app.dto.ResumeVersionPinResponse;
import com.careerportal.app.model.Resume;
import com.careerportal.app.model.ResumeVersionPin;
import com.careerportal.app.model.User;
import com.careerportal.app.repository.ResumeRepository;
import com.careerportal.app.repository.ResumeVersionPinRepository;
import com.careerportal.app.repository.UserRepository;
import com.careerportal.app.repository.ApplicationRepository;
import com.careerportal.app.ai.repository.AIResumeAnalysisRepository;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.web.multipart.MultipartFile;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.List;
import java.util.Locale;
import java.util.UUID;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.support.TransactionSynchronization;
import org.springframework.transaction.support.TransactionSynchronizationManager;
import org.springframework.http.HttpStatus;
import org.springframework.web.server.ResponseStatusException;

@Service
public class ResumeService {

    private static final long MAX_FILE_SIZE_BYTES = 5L * 1024 * 1024;
    private static final int MAX_PREVIEW_CHARS = 20_000;
    private static final Logger logger = LoggerFactory.getLogger(ResumeService.class);

    private final ResumeRepository resumeRepository;
    private final UserRepository userRepository;
    private final ApplicationRepository applicationRepository;
    private final AIResumeAnalysisRepository analysisRepository;
    private final ResumeVersionPinRepository pinRepository;
    private final ResumeTextExtractionService textExtractionService;

    @Value("${app.file.upload-dir:uploads/resumes}")
    private String uploadDir;

    @Autowired
    public ResumeService(
            ResumeRepository resumeRepository,
            UserRepository userRepository,
            ApplicationRepository applicationRepository,
            AIResumeAnalysisRepository analysisRepository,
            ResumeVersionPinRepository pinRepository,
            ResumeTextExtractionService textExtractionService) {
        this.resumeRepository = resumeRepository;
        this.userRepository = userRepository;
        this.applicationRepository = applicationRepository;
        this.analysisRepository = analysisRepository;
        this.pinRepository = pinRepository;
        this.textExtractionService = textExtractionService;
    }

    public ResumeService(
            ResumeRepository resumeRepository,
            UserRepository userRepository,
            ApplicationRepository applicationRepository,
            AIResumeAnalysisRepository analysisRepository) {
        this(resumeRepository, userRepository, applicationRepository, analysisRepository, null, null);
    }

    @Transactional
    public Resume uploadResume(Long userId, MultipartFile file)
            throws IOException {

        String extension = validateFile(file);
        String originalFileName = file.getOriginalFilename();

        User user = userRepository.findByIdForUpdate(userId)
                .orElseThrow(() -> new RuntimeException("User not found."));

        String storedFileName = UUID.randomUUID() + "." + extension;
        Path filePath = storeFile(file, storedFileName);

        Resume resume = new Resume();
        resume.setOriginalFileName(originalFileName);
        resume.setStoredFileName(storedFileName);
        resume.setFilePath(filePath.toString());
        resume.setContentType(file.getContentType());
        resume.setFileSize(file.getSize());
        resume.setUser(user);
        resume.setVersionNumber(nextVersion(userId));
        resume.setDefaultResume(!resumeRepository.existsByUserIdAndDefaultResumeTrue(userId));

        try {
            return resumeRepository.save(resume);
        } catch (RuntimeException e) {
            deleteUnpersistedFile(filePath, e);
            throw e;
        }
    }

    @Transactional
    public Resume replaceResume(Long resumeId, Long userId, MultipartFile file)
            throws IOException {

        String extension = validateFile(file);
        Resume previous = findResume(resumeId, userId);
        User user = userRepository.findByIdForUpdate(userId)
                .orElseThrow(() -> new RuntimeException("User not found."));
        String storedFileName = UUID.randomUUID() + "." + extension;
        Path newFilePath = storeFile(file, storedFileName);

        Resume resume = new Resume();
        resume.setOriginalFileName(file.getOriginalFilename());
        resume.setStoredFileName(storedFileName);
        resume.setFilePath(newFilePath.toString());
        resume.setContentType(file.getContentType());
        resume.setFileSize(file.getSize());
        resume.setUser(user);
        resume.setVersionNumber(nextVersion(userId));
        resume.setSupersedesResumeId(previous.getId());
        resume.setDefaultResume(previous.isDefaultResume());
        if (previous.isDefaultResume()) resumeRepository.clearDefaultForUser(userId);

        Resume savedResume;
        try {
            savedResume = resumeRepository.save(resume);
        } catch (RuntimeException e) {
            deleteUnpersistedFile(newFilePath, e);
            throw e;
        }

        return savedResume;
    }

    public Path getResumeFilePath(Long resumeId, Long userId) {
        return Paths.get(getResume(resumeId, userId).getFilePath())
                .toAbsolutePath()
                .normalize();
    }

    public Resume getResume(Long resumeId, Long userId) {
        Resume resume = findResume(resumeId, userId);
        Path filePath = Paths.get(resume.getFilePath())
                .toAbsolutePath()
                .normalize();

        if (!Files.exists(filePath) || !Files.isRegularFile(filePath)) {
            throw new ResponseStatusException(
                    HttpStatus.NOT_FOUND, "Resume file not found on server.");
        }

        return resume;
    }

    @Transactional
    public void deleteResume(Long resumeId, Long userId) throws IOException {

        Resume resume = findResume(resumeId, userId);
        if (pinRepository != null && pinRepository.existsByResumeId(resumeId)) {
            throw new ResponseStatusException(HttpStatus.CONFLICT,
                    "This resume version is pinned and cannot be deleted.");
        }
        if (applicationRepository.existsByResumeId(resumeId)
                || analysisRepository.existsByResumeIdAndUser_Id(resumeId, userId)) {
            throw new ResponseStatusException(HttpStatus.CONFLICT,
                    "This resume version is linked to an application or analysis and cannot be deleted.");
        }

        Path staged = null;
        if (resume.getFilePath() != null) {
            Path filePath = Paths.get(resume.getFilePath()).toAbsolutePath().normalize();
            if (Files.exists(filePath)) {
                staged = filePath.resolveSibling(filePath.getFileName() + ".deleting-" + UUID.randomUUID());
                Files.move(filePath, staged);
            }
        }
        try {
            if (resume.isDefaultResume()) {
                resumeRepository.clearDefaultForUser(userId);
                resumeRepository.findTopByUserIdAndIdNotOrderByUploadedAtDesc(userId, resumeId)
                        .ifPresent(next -> { next.setDefaultResume(true); resumeRepository.save(next); });
            }
            resumeRepository.delete(resume);
        } catch (RuntimeException exception) {
            restoreStagedFile(resume, staged, exception);
            throw exception;
        }
        if (staged != null) {
            Path stagedFile = staged;
            if (TransactionSynchronizationManager.isSynchronizationActive()) {
                TransactionSynchronizationManager.registerSynchronization(new TransactionSynchronization() {
                    @Override public void afterCommit() {
                        try { Files.deleteIfExists(stagedFile); }
                        catch (IOException exception) {
                            logger.warn("Staged resume file cleanup failed for resume {}", resumeId);
                        }
                    }
                    @Override public void afterCompletion(int status) {
                        if (status != STATUS_COMMITTED) {
                            try { Files.move(stagedFile, Paths.get(resume.getFilePath()).toAbsolutePath().normalize()); }
                            catch (IOException exception) {
                                logger.error("Could not restore staged resume file for resume {}", resumeId);
                            }
                        }
                    }
                });
            } else {
                Files.deleteIfExists(stagedFile);
            }
        }
    }

    @Transactional
    public Resume setDefaultResume(Long resumeId, Long userId) {
        Resume selected = findResume(resumeId, userId);
        userRepository.findByIdForUpdate(userId)
                .orElseThrow(() -> new RuntimeException("User not found."));
        resumeRepository.clearDefaultForUser(userId);
        selected.setDefaultResume(true);
        return resumeRepository.save(selected);
    }

    public List<Resume> getResumeHistory(Long userId) {
        List<Resume> resumes = resumeRepository.findByUserIdOrderByUploadedAtDesc(userId);
        if (!resumes.isEmpty() && resumes.stream().noneMatch(Resume::isDefaultResume)) {
            resumes.get(0).setDefaultResume(true);
            resumeRepository.save(resumes.get(0));
        }
        return resumes;
    }

    @Transactional(readOnly = true)
    public Resume getDefaultResume(Long userId) {
        return resumeRepository.findFirstByUserIdAndDefaultResumeTrueOrderByUploadedAtDesc(userId)
                .or(() -> resumeRepository.findByUserIdOrderByUploadedAtDesc(userId).stream().findFirst())
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND, "No default resume found."));
    }

    @Transactional(readOnly = true)
    public ResumeTextPreviewResponse getTextPreview(Long resumeId, Long userId) throws IOException {
        Resume resume = getResume(resumeId, userId);
        String extracted = textExtractionService != null
                ? textExtractionService.extractText(resume)
                : "";
        String normalized = extracted == null ? "" : extracted.trim();
        boolean truncated = normalized.length() > MAX_PREVIEW_CHARS;
        String preview = truncated ? normalized.substring(0, MAX_PREVIEW_CHARS) : normalized;
        String fileName = resume.getOriginalFileName() == null ? "" : resume.getOriginalFileName();
        int dot = fileName.lastIndexOf('.');
        String fileType = dot >= 0 && dot < fileName.length() - 1
                ? fileName.substring(dot + 1).toLowerCase(Locale.ROOT)
                : "";
        return new ResumeTextPreviewResponse(
                resume.getId(),
                fileName,
                fileType,
                resume.getVersionNumber(),
                preview,
                normalized.length(),
                truncated);
    }

    @Transactional
    public ResumeVersionPinResponse pinVersion(Long resumeId, Long userId, String label) {
        if (pinRepository == null) {
            throw new ResponseStatusException(HttpStatus.SERVICE_UNAVAILABLE, "Version pinning is unavailable.");
        }
        Resume resume = findResume(resumeId, userId);
        var existing = pinRepository.findByUserIdAndResumeId(userId, resumeId);
        if (existing.isPresent()) {
            return ResumeVersionPinResponse.from(existing.get());
        }
        User user = userRepository.findById(userId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "User not found."));
        String safeLabel = (label == null || label.isBlank())
                ? "Pinned v" + resume.getVersionNumber()
                : label.trim();
        if (safeLabel.length() > 120) {
            safeLabel = safeLabel.substring(0, 120);
        }
        ResumeVersionPin pin = new ResumeVersionPin();
        pin.setUser(user);
        pin.setResume(resume);
        pin.setVersionNumber(resume.getVersionNumber());
        pin.setLabel(safeLabel);
        pin.setFileNameSnapshot(resume.getOriginalFileName() == null ? "resume" : resume.getOriginalFileName());
        return ResumeVersionPinResponse.from(pinRepository.save(pin));
    }

    @Transactional(readOnly = true)
    public List<ResumeVersionPinResponse> listPins(Long userId) {
        if (pinRepository == null) return List.of();
        return pinRepository.findByUserIdOrderByPinnedAtDescIdDesc(userId).stream()
                .map(ResumeVersionPinResponse::from)
                .toList();
    }

    @Transactional(readOnly = true)
    public List<Resume> listVersions(Long resumeId, Long userId) {
        findResume(resumeId, userId);
        return resumeRepository.findByUserIdOrderByUploadedAtDesc(userId).stream()
                .sorted((a, b) -> Integer.compare(b.getVersionNumber(), a.getVersionNumber()))
                .toList();
    }

    private int nextVersion(Long userId) {
        return resumeRepository.findTopByUserIdOrderByVersionNumberDesc(userId)
                .map(resume -> resume.getVersionNumber() + 1).orElse(1);
    }

    private void restoreStagedFile(Resume resume, Path staged, RuntimeException original) {
        if (staged == null) return;
        try { Files.move(staged, Paths.get(resume.getFilePath()).toAbsolutePath().normalize()); }
        catch (IOException restoreError) { original.addSuppressed(restoreError); }
    }

    private String validateFile(MultipartFile file) {
        if (file == null || file.isEmpty()) {
            throw new IllegalArgumentException("Please select a file.");
        }

        if (file.getSize() > MAX_FILE_SIZE_BYTES) {
            throw new IllegalArgumentException(
                    "File size must not exceed 5 MB.");
        }

        String originalFileName = file.getOriginalFilename();
        if (originalFileName == null || originalFileName.isBlank()) {
            throw new IllegalArgumentException("Invalid file name.");
        }

        int extensionIndex = originalFileName.lastIndexOf('.');
        if (extensionIndex <= 0 || extensionIndex == originalFileName.length() - 1) {
            throw new IllegalArgumentException(
                    "Only PDF and DOCX files are allowed.");
        }

        String extension = originalFileName.substring(extensionIndex + 1)
                .toLowerCase(Locale.ROOT);
        if (!extension.equals("pdf") && !extension.equals("docx")) {
            throw new IllegalArgumentException(
                    "Only PDF and DOCX files are allowed.");
        }

        return extension;
    }

    private Path storeFile(MultipartFile file, String storedFileName)
            throws IOException {
        Path directory = Paths.get(uploadDir)
                .toAbsolutePath()
                .normalize();
        Files.createDirectories(directory);

        Path filePath = directory.resolve(storedFileName).normalize();
        if (!filePath.startsWith(directory)) {
            throw new IllegalArgumentException("Invalid file path.");
        }

        try (var inputStream = file.getInputStream()) {
            Files.copy(inputStream, filePath);
        } catch (IOException e) {
            try {
                Files.deleteIfExists(filePath);
            } catch (IOException cleanupError) {
                e.addSuppressed(cleanupError);
            }
            throw e;
        }

        return filePath;
    }

    private Resume findResume(Long resumeId, Long userId) {
        return resumeRepository.findByIdAndUserId(resumeId, userId)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND, "Resume not found."));
    }

    private void deleteUnpersistedFile(Path filePath, RuntimeException error) {
        try {
            Files.deleteIfExists(filePath);
        } catch (IOException cleanupError) {
            error.addSuppressed(cleanupError);
        }
    }

}
