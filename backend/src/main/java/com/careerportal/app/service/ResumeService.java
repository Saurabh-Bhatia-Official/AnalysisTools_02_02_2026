
package com.careerportal.app.service;

import com.careerportal.app.model.Resume;
import com.careerportal.app.model.User;
import com.careerportal.app.repository.ResumeRepository;
import com.careerportal.app.repository.UserRepository;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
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

@Service
public class ResumeService {

    private static final long MAX_FILE_SIZE_BYTES = 5L * 1024 * 1024;
    private static final Logger logger = LoggerFactory.getLogger(ResumeService.class);

    private final ResumeRepository resumeRepository;
    private final UserRepository userRepository;

    @Value("${app.file.upload-dir:uploads/resumes}")
    private String uploadDir;

    public ResumeService(
            ResumeRepository resumeRepository,
            UserRepository userRepository) {
        this.resumeRepository = resumeRepository;
        this.userRepository = userRepository;
    }

    public Resume uploadResume(Long userId, MultipartFile file)
            throws IOException {

        String extension = validateFile(file);
        String originalFileName = file.getOriginalFilename();

        User user = userRepository.findById(userId)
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

        try {
            return resumeRepository.save(resume);
        } catch (RuntimeException e) {
            deleteUnpersistedFile(filePath, e);
            throw e;
        }
    }

    public Resume replaceResume(Long resumeId, Long userId, MultipartFile file)
            throws IOException {

        String extension = validateFile(file);
        Resume resume = findResume(resumeId, userId);
        Path oldFilePath = Paths.get(resume.getFilePath())
                .toAbsolutePath()
                .normalize();
        String storedFileName = UUID.randomUUID() + "." + extension;
        Path newFilePath = storeFile(file, storedFileName);

        resume.setOriginalFileName(file.getOriginalFilename());
        resume.setStoredFileName(storedFileName);
        resume.setFilePath(newFilePath.toString());
        resume.setContentType(file.getContentType());
        resume.setFileSize(file.getSize());

        Resume savedResume;
        try {
            savedResume = resumeRepository.save(resume);
        } catch (RuntimeException e) {
            deleteUnpersistedFile(newFilePath, e);
            throw e;
        }

        if (!oldFilePath.equals(newFilePath)) {
            try {
                Files.deleteIfExists(oldFilePath);
            } catch (IOException e) {
                logger.warn("Replaced resume, but could not remove its previous file: {}",
                        oldFilePath, e);
            }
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
            throw new RuntimeException("Resume file not found on server.");
        }

        return resume;
    }

    public void deleteResume(Long resumeId, Long userId) throws IOException {

        Resume resume = findResume(resumeId, userId);

        Path filePath = Paths.get(resume.getFilePath())
                .toAbsolutePath()
                .normalize();

        Files.deleteIfExists(filePath);

        resumeRepository.delete(resume);
    }

    public List<Resume> getResumeHistory(Long userId) {

        return resumeRepository
                .findByUserIdOrderByUploadedAtDesc(userId);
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
                .orElseThrow(() -> new RuntimeException("Resume not found."));
    }

    private void deleteUnpersistedFile(Path filePath, RuntimeException error) {
        try {
            Files.deleteIfExists(filePath);
        } catch (IOException cleanupError) {
            error.addSuppressed(cleanupError);
        }
    }

}
