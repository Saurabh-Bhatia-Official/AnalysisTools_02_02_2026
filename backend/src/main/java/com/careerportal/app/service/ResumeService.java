
package com.careerportal.app.service;

import com.careerportal.app.model.Resume;
import com.careerportal.app.model.User;
import com.careerportal.app.repository.ResumeRepository;
import com.careerportal.app.repository.UserRepository;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.web.multipart.MultipartFile;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.UUID;

import java.util.List;

@Service
public class ResumeService {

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

        if (file == null || file.isEmpty()) {
            throw new IllegalArgumentException("Please select a file.");
        }

        // Maximum file size: 5 MB
        if (file.getSize() > 5 * 1024 * 1024) {
            throw new IllegalArgumentException(
                    "File size must not exceed 5 MB.");
        }

        String originalFileName = file.getOriginalFilename();

        if (originalFileName == null || originalFileName.isBlank()) {
            throw new IllegalArgumentException("Invalid file name.");
        }

        String extension = originalFileName
                .substring(originalFileName.lastIndexOf('.') + 1)
                .toLowerCase();

        if (!extension.equals("pdf") && !extension.equals("docx")) {
            throw new IllegalArgumentException(
                    "Only PDF and DOCX files are allowed.");
        }

        User user = userRepository.findById(userId)
                .orElseThrow(() -> new RuntimeException("User not found."));

        String storedFileName = UUID.randomUUID() + "." + extension;

        Path directory = Paths.get(uploadDir)
                .toAbsolutePath()
                .normalize();

        Files.createDirectories(directory);

        Path filePath = directory.resolve(storedFileName).normalize();

        if (!filePath.startsWith(directory)) {
            throw new IllegalArgumentException("Invalid file path.");
        }

        Files.copy(file.getInputStream(), filePath);

        Resume resume = new Resume();
        resume.setOriginalFileName(originalFileName);
        resume.setStoredFileName(storedFileName);
        resume.setFilePath(filePath.toString());
        resume.setContentType(file.getContentType());
        resume.setFileSize(file.getSize());
        resume.setUser(user);

        return resumeRepository.save(resume);
    }

    public Path getResumeFilePath(Long resumeId, Long userId) {

        Resume resume = resumeRepository
                .findByIdAndUserId(resumeId, userId)
                .orElseThrow(() -> new RuntimeException("Resume not found."));

        Path filePath = Paths.get(resume.getFilePath())
                .toAbsolutePath()
                .normalize();

        if (!Files.exists(filePath) || !Files.isRegularFile(filePath)) {
            throw new RuntimeException("Resume file not found on server.");
        }

        return filePath;
    }

    public void deleteResume(Long resumeId, Long userId) throws IOException {

        Resume resume = resumeRepository
                .findByIdAndUserId(resumeId, userId)
                .orElseThrow(() -> new RuntimeException("Resume not found."));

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

}
