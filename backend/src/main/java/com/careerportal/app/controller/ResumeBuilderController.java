package com.careerportal.app.controller;

import com.careerportal.app.dto.ResumeBuilderDraftDto;
import com.careerportal.app.service.ResumeBuilderService;
import jakarta.validation.Valid;
import org.springframework.http.ContentDisposition;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.io.IOException;
import java.nio.charset.StandardCharsets;

@PreAuthorize("hasRole('CANDIDATE')")
@RestController
@RequestMapping("/api/resume-builder/draft")
public class ResumeBuilderController {

    private final ResumeBuilderService resumeBuilderService;

    public ResumeBuilderController(ResumeBuilderService resumeBuilderService) {
        this.resumeBuilderService = resumeBuilderService;
    }

    @GetMapping
    public ResponseEntity<ResumeBuilderDraftDto> getDraft(
            Authentication authentication) {
        return ResponseEntity.ok(
                resumeBuilderService.getDraft(authentication.getName()));
    }

    @PutMapping
    public ResponseEntity<ResumeBuilderDraftDto> saveDraft(
            @Valid @RequestBody ResumeBuilderDraftDto draft,
            Authentication authentication) {
        return ResponseEntity.ok(
                resumeBuilderService.saveDraft(authentication.getName(), draft));
    }

    @GetMapping("/pdf")
    public ResponseEntity<byte[]> downloadPdf(
            Authentication authentication) throws IOException {
        byte[] pdf = resumeBuilderService.generatePdf(authentication.getName());
        return ResponseEntity.ok()
                .header(
                        HttpHeaders.CONTENT_DISPOSITION,
                        ContentDisposition.attachment()
                                .filename("resume.pdf", StandardCharsets.UTF_8)
                                .build()
                                .toString())
                .contentType(MediaType.APPLICATION_PDF)
                .contentLength(pdf.length)
                .body(pdf);
    }
}
