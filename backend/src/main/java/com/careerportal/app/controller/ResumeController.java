
package com.careerportal.app.controller;

import com.careerportal.app.dto.ResumeParsedData;
import com.careerportal.app.dto.ResumeResponse;
import com.careerportal.app.dto.ResumeTextPreviewResponse;
import com.careerportal.app.dto.ResumeVersionPinResponse;
import com.careerportal.app.model.Resume;
import com.careerportal.app.model.User;
import com.careerportal.app.repository.UserRepository;
import com.careerportal.app.service.ResumeParsingService;
import com.careerportal.app.service.ResumeService;

import org.springframework.core.io.Resource;
import org.springframework.core.io.FileSystemResource;

import org.springframework.http.ContentDisposition;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;

import org.springframework.security.core.Authentication;

import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;
import org.springframework.web.multipart.MaxUploadSizeExceededException;
import org.springframework.web.server.ResponseStatusException;

import org.springframework.security.access.prepost.PreAuthorize;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Path;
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

    @PostMapping("/upload")
    public ResponseEntity<?> uploadResume(
            @RequestParam("file") MultipartFile file,
            Authentication authentication) {

        try {
            User user = getLoggedInUser(authentication);

            Resume resume = resumeService.uploadResume(
                    user.getId(), file);

            return ResponseEntity.status(HttpStatus.CREATED)
                    .body(ResumeResponse.from(resume));

        } catch (IllegalArgumentException e) {
            return ResponseEntity.badRequest()
                    .body(Map.of("message", e.getMessage()));

        } catch (IOException e) {
            return ResponseEntity.status(HttpStatus.INTERNAL_SERVER_ERROR)
                    .body(Map.of("message", "File upload failed."));
        }
    }

    @GetMapping("/{resumeId}/download")
    public ResponseEntity<?> downloadResume(
            @PathVariable Long resumeId,
            Authentication authentication) {

        try {
            User user = getLoggedInUser(authentication);

            Resume resume = resumeService.getResume(resumeId, user.getId());
            Path filePath = Path.of(resume.getFilePath())
                    .toAbsolutePath()
                    .normalize();

            Resource resource = new FileSystemResource(filePath);

            if (!resource.exists() || !resource.isReadable()) {
                return ResponseEntity.notFound().build();
            }

            return ResponseEntity.ok()
                    .contentType(MediaType.APPLICATION_OCTET_STREAM)
                    .header(
                            HttpHeaders.CONTENT_DISPOSITION,
                            ContentDisposition.attachment()
                                    .filename(resume.getOriginalFileName(), StandardCharsets.UTF_8)
                                    .build()
                                    .toString())
                    .body(resource);

        } catch (ResponseStatusException e) {
            return ResponseEntity.status(e.getStatusCode())
                    .body(Map.of("message", e.getReason() == null ? "Resume not found or unavailable." : e.getReason()));
        } catch (RuntimeException e) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND)
                    .body(Map.of("message",
                            "Resume not found or unavailable."));
        }
    }

    @PatchMapping("/{resumeId}/default")
    public ResponseEntity<ResumeResponse> setDefaultResume(
            @PathVariable Long resumeId, Authentication authentication) {
        User user = getLoggedInUser(authentication);
        return ResponseEntity.ok(ResumeResponse.from(
                resumeService.setDefaultResume(resumeId, user.getId())));
    }

    @GetMapping("/default")
    public ResponseEntity<ResumeResponse> getDefaultResume(Authentication authentication) {
        User user = getLoggedInUser(authentication);
        return ResponseEntity.ok(ResumeResponse.from(
                resumeService.getDefaultResume(user.getId())));
    }

    @PutMapping("/default")
    public ResponseEntity<ResumeResponse> updateDefaultResume(
            @jakarta.validation.Valid @RequestBody DefaultResumeRequest request,
            Authentication authentication) {
        User user = getLoggedInUser(authentication);
        return ResponseEntity.ok(ResumeResponse.from(
                resumeService.setDefaultResume(request.resumeId(), user.getId())));
    }

    @GetMapping("/{resumeId}/preview")
    public ResponseEntity<ResumeTextPreviewResponse> previewResumeText(
            @PathVariable Long resumeId,
            Authentication authentication) throws IOException {
        User user = getLoggedInUser(authentication);
        return ResponseEntity.ok(resumeService.getTextPreview(resumeId, user.getId()));
    }

    @GetMapping("/{resumeId}/versions")
    public ResponseEntity<List<ResumeResponse>> getResumeVersions(
            @PathVariable Long resumeId,
            Authentication authentication) {
        User user = getLoggedInUser(authentication);
        return ResponseEntity.ok(resumeService.listVersions(resumeId, user.getId()).stream()
                .map(ResumeResponse::from)
                .toList());
    }

    @PostMapping("/{resumeId}/pin")
    public ResponseEntity<ResumeVersionPinResponse> pinResumeVersion(
            @PathVariable Long resumeId,
            @RequestBody(required = false) PinResumeRequest request,
            Authentication authentication) {
        User user = getLoggedInUser(authentication);
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(resumeService.pinVersion(
                        resumeId, user.getId(), request == null ? null : request.label()));
    }

    @GetMapping("/pins")
    public ResponseEntity<List<ResumeVersionPinResponse>> listPinnedVersions(
            Authentication authentication) {
        User user = getLoggedInUser(authentication);
        return ResponseEntity.ok(resumeService.listPins(user.getId()));
    }

    public record DefaultResumeRequest(
            @jakarta.validation.constraints.NotNull
            @jakarta.validation.constraints.Positive Long resumeId) { }

    public record PinResumeRequest(
            @jakarta.validation.constraints.Size(max = 120) String label) { }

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

        } catch (ResponseStatusException e) {
            return ResponseEntity.status(e.getStatusCode())
                    .body(Map.of("message", e.getReason() == null ? "Resume could not be deleted." : e.getReason()));
        } catch (RuntimeException e) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND)
                    .body(Map.of("message", e.getMessage()));
        }
    }

    @GetMapping("/history")
    public ResponseEntity<?> getResumeHistory(
            Authentication authentication) {

        try {
            User user = getLoggedInUser(authentication);

            List<Resume> resumes =
                    resumeService.getResumeHistory(user.getId());

            List<ResumeResponse> response = resumes.stream()
                    .map(ResumeResponse::from)
                    .toList();

            return ResponseEntity.ok(response);

        } catch (ResponseStatusException e) {
            return ResponseEntity.status(e.getStatusCode())
                    .body(Map.of("message",
                            e.getReason() == null ? "Unable to load resume history." : e.getReason()));
        } catch (RuntimeException e) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND)
                    .body(Map.of("message", e.getMessage()));
        }
    }

    @PostMapping("/{resumeId}/replace")
    public ResponseEntity<?> replaceResume(
            @PathVariable Long resumeId,
            @RequestParam("file") MultipartFile file,
            Authentication authentication) {

        try {
            User user = getLoggedInUser(authentication);
            Resume resume = resumeService.replaceResume(
                    resumeId, user.getId(), file);

            return ResponseEntity.ok(ResumeResponse.from(resume));
        } catch (IllegalArgumentException e) {
            return ResponseEntity.badRequest()
                    .body(Map.of("message", e.getMessage()));
        } catch (IOException e) {
            return ResponseEntity.status(HttpStatus.INTERNAL_SERVER_ERROR)
                    .body(Map.of("message", "File replacement failed."));
        } catch (ResponseStatusException e) {
            return ResponseEntity.status(e.getStatusCode())
                    .body(Map.of("message",
                            e.getReason() == null ? "Resume could not be replaced." : e.getReason()));
        } catch (RuntimeException e) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND)
                    .body(Map.of("message", e.getMessage()));
        }
    }

    @ExceptionHandler(MaxUploadSizeExceededException.class)
    public ResponseEntity<Map<String, String>> handleMaxUploadSizeExceeded(
            MaxUploadSizeExceededException exception) {
        return ResponseEntity.status(HttpStatus.PAYLOAD_TOO_LARGE)
                .body(Map.of("message", "File size must not exceed 5 MB."));
    }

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

        } catch (ResponseStatusException e) {
            return ResponseEntity.status(e.getStatusCode())
                    .body(Map.of("message",
                            e.getReason() == null ? "Resume could not be parsed." : e.getReason()));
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
