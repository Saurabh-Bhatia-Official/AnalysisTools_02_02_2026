
package com.careerportal.app.controller;

import com.careerportal.app.dto.ResumeParsedData;
import com.careerportal.app.model.Resume;
import com.careerportal.app.model.User;
import com.careerportal.app.repository.UserRepository;
import com.careerportal.app.service.ResumeParsingService;
import com.careerportal.app.service.ResumeService;

import org.springframework.core.io.Resource;
import org.springframework.core.io.UrlResource;

import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;

import org.springframework.security.core.Authentication;

import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;

import org.springframework.security.access.prepost.PreAuthorize;

import java.io.IOException;
import java.nio.file.Path;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

@PreAuthorize("hasRole('CANDIDATE')")
@RestController
@RequestMapping("/api/resumes")
public class ResumeController {

    private final ResumeService resumeService;
    private final ResumeParsingService resumeParsingService;
    private final UserRepository userRepository;

    public ResumeController(
            ResumeService resumeService,
            ResumeParsingService resumeParsingService,
            UserRepository userRepository) {

        this.resumeService = resumeService;
        this.resumeParsingService = resumeParsingService;
        this.userRepository = userRepository;
    }

    // 1. Upload Resume API
    @PostMapping("/upload")
    public ResponseEntity<?> uploadResume(
            @RequestParam("file") MultipartFile file,
            Authentication authentication) {

        try {
            User user = getLoggedInUser(authentication);

            Resume resume = resumeService.uploadResume(
                    user.getId(), file);

            Map<String, Object> response = new LinkedHashMap<>();
            response.put("message", "Resume uploaded successfully.");
            response.put("resumeId", resume.getId());
            response.put("fileName", resume.getOriginalFileName());
            response.put("uploadedAt", resume.getUploadedAt());

            return ResponseEntity.status(HttpStatus.CREATED)
                    .body(response);

        } catch (IllegalArgumentException e) {
            return ResponseEntity.badRequest()
                    .body(Map.of("message", e.getMessage()));

        } catch (IOException e) {
            return ResponseEntity.status(HttpStatus.INTERNAL_SERVER_ERROR)
                    .body(Map.of("message", "File upload failed."));
        }
    }

    // 2. Download Resume API
    @GetMapping("/{resumeId}/download")
    public ResponseEntity<?> downloadResume(
            @PathVariable Long resumeId,
            Authentication authentication) {

        try {
            User user = getLoggedInUser(authentication);

            Path filePath = resumeService.getResumeFilePath(
                    resumeId, user.getId());

            Resource resource = new UrlResource(filePath.toUri());

            if (!resource.exists() || !resource.isReadable()) {
                return ResponseEntity.notFound().build();
            }

            String fileName = filePath.getFileName().toString();

            return ResponseEntity.ok()
                    .contentType(MediaType.APPLICATION_OCTET_STREAM)
                    .header(
                            HttpHeaders.CONTENT_DISPOSITION,
                            "attachment; filename=\"" + fileName + "\"")
                    .body(resource);

        } catch (Exception e) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND)
                    .body(Map.of("message",
                            "Resume not found or unavailable."));
        }
    }

    // 3. Delete Resume API
    @DeleteMapping("/{resumeId}")
    public ResponseEntity<?> deleteResume(
            @PathVariable Long resumeId,
            Authentication authentication) {

        try {
            User user = getLoggedInUser(authentication);

            resumeService.deleteResume(resumeId, user.getId());

            return ResponseEntity.ok(
                    Map.of("message", "Resume deleted successfully."));

        } catch (IOException e) {
            return ResponseEntity.status(HttpStatus.INTERNAL_SERVER_ERROR)
                    .body(Map.of("message",
                            "Unable to delete resume file."));

        } catch (RuntimeException e) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND)
                    .body(Map.of("message", e.getMessage()));
        }
    }

    // 4. Resume History API
    @GetMapping("/history")
    public ResponseEntity<?> getResumeHistory(
            Authentication authentication) {

        try {
            User user = getLoggedInUser(authentication);

            List<Resume> resumes =
                    resumeService.getResumeHistory(user.getId());

            List<Map<String, Object>> response = resumes.stream()
                    .map(resume -> {
                        Map<String, Object> item =
                                new LinkedHashMap<>();

                        item.put("resumeId", resume.getId());
                        item.put("fileName",
                                resume.getOriginalFileName());
                        item.put("fileSize", resume.getFileSize());
                        item.put("uploadedAt", resume.getUploadedAt());

                        return item;
                    })
                    .toList();

            return ResponseEntity.ok(response);

        } catch (RuntimeException e) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND)
                    .body(Map.of("message", e.getMessage()));
        }
    }

    // 5. Resume Parsing API
    @GetMapping("/{resumeId}/parse")
    public ResponseEntity<?> parseResume(
            @PathVariable Long resumeId,
            Authentication authentication) {

        try {
            User user = getLoggedInUser(authentication);

            ResumeParsedData result =
                    resumeParsingService.parseResume(
                            resumeId, user.getId());

            return ResponseEntity.ok(result);

        } catch (IOException e) {
            return ResponseEntity.status(HttpStatus.INTERNAL_SERVER_ERROR)
                    .body(Map.of("message", "Resume parsing failed."));

        } catch (RuntimeException e) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND)
                    .body(Map.of("message", e.getMessage()));
        }
    }

    // Common method to get logged-in user
    private User getLoggedInUser(Authentication authentication) {

        if (authentication == null ||
                !authentication.isAuthenticated()) {
            throw new RuntimeException("User is not authenticated.");
        }

        String email = authentication.getName();

        return userRepository.findByEmail(email)
                .orElseThrow(() ->
                        new RuntimeException("User not found."));
    }
}
