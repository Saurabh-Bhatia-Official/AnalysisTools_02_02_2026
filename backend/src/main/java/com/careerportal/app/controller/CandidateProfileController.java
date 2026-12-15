
package com.careerportal.app.controller;

import com.careerportal.app.dto.CandidateProfileResponse;
import com.careerportal.app.model.Resume;
import com.careerportal.app.service.CandidateProfileService;

import org.springframework.core.io.Resource;
import org.springframework.core.io.UrlResource;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

import java.nio.file.Path;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/candidates")
public class CandidateProfileController {

    private final CandidateProfileService candidateProfileService;

    public CandidateProfileController(
            CandidateProfileService candidateProfileService) {
        this.candidateProfileService = candidateProfileService;
    }

    // 1. View candidate profile
    @GetMapping("/{candidateId}/profile")
    @PreAuthorize("hasAnyRole('ADMIN', 'CANDIDATE')")
    public ResponseEntity<CandidateProfileResponse> getCandidateProfile(
            @PathVariable Long candidateId,
            Authentication authentication) {

        CandidateProfileResponse response =
                candidateProfileService.getCandidateProfile(
                        candidateId,
                        authentication.getName()
                );

        return ResponseEntity.ok(response);
    }

    // 2. View candidate's resume list
    @GetMapping("/{candidateId}/resumes")
    @PreAuthorize("hasAnyRole('ADMIN', 'CANDIDATE')")
    public ResponseEntity<?> getCandidateResumes(
            @PathVariable Long candidateId,
            Authentication authentication) {

        List<Resume> resumes =
                candidateProfileService.getCandidateResumes(
                        candidateId,
                        authentication.getName()
                );

        List<Map<String, Object>> response = resumes.stream()
                .map(resume -> {
                    Map<String, Object> item = new LinkedHashMap<>();

                    item.put("resumeId", resume.getId());
                    item.put("fileName", resume.getOriginalFileName());
                    item.put("fileSize", resume.getFileSize());
                    item.put("uploadedAt", resume.getUploadedAt());

                    return item;
                })
                .toList();

        return ResponseEntity.ok(response);
    }

    // 3. Download candidate resume
    @GetMapping("/{candidateId}/resumes/{resumeId}/download")
    @PreAuthorize("hasAnyRole('ADMIN', 'CANDIDATE')")
    public ResponseEntity<?> downloadCandidateResume(
            @PathVariable Long candidateId,
            @PathVariable Long resumeId,
            Authentication authentication) {

        try {
            Path filePath =
                    candidateProfileService.getCandidateResumeFilePath(
                            candidateId,
                            resumeId,
                            authentication.getName()
                    );

            Resource resource = new UrlResource(filePath.toUri());

            if (!resource.exists() || !resource.isReadable()) {
                return ResponseEntity.notFound().build();
            }

            return ResponseEntity.ok()
                    .contentType(MediaType.APPLICATION_OCTET_STREAM)
                    .header(
                            HttpHeaders.CONTENT_DISPOSITION,
                            "attachment; filename=\"" +
                                    filePath.getFileName() + "\""
                    )
                    .body(resource);

        } catch (RuntimeException e) {
            return ResponseEntity.status(404)
                    .body(Map.of("message", e.getMessage()));

        } catch (Exception e) {
            return ResponseEntity.internalServerError()
                    .body(Map.of("message", "Resume download failed."));
        }
    }
}
