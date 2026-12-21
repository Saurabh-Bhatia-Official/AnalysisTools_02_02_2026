package com.careerportal.app.service;

import com.careerportal.app.dto.ResumeBuilderDraftDto;
import com.careerportal.app.dto.ResumeBuilderDraftDto.Project;
import org.apache.pdfbox.Loader;
import org.apache.pdfbox.pdmodel.PDDocument;
import org.apache.pdfbox.text.PDFTextStripper;
import org.junit.jupiter.api.Test;

import java.util.List;

import static org.junit.jupiter.api.Assertions.assertTrue;

class ResumeBuilderPdfServiceTest {

    @Test
    void generatesPdfContainingResumeSectionsAndProjects() throws Exception {
        ResumeBuilderDraftDto draft = new ResumeBuilderDraftDto(
                "Jordan Candidate",
                "Platform Engineer",
                "jordan@example.com",
                "555-0101",
                "Remote",
                "Builds reliable services.",
                List.of("Java", "Kubernetes"),
                List.of(),
                List.of(),
                List.of(new Project(
                        "Deployment Portal",
                        "Creator",
                        "2025",
                        "Automated service deployments.",
                        List.of("Java", "Docker"))));

        byte[] pdf = new ResumeBuilderPdfService().generatePdf(draft);

        try (PDDocument document = Loader.loadPDF(pdf)) {
            String text = new PDFTextStripper().getText(document);
            assertTrue(text.contains("Jordan Candidate"));
            assertTrue(text.contains("SKILLS"));
            assertTrue(text.contains("PROJECTS"));
            assertTrue(text.contains("Deployment Portal"));
            assertTrue(text.contains("Java, Docker"));
        }
    }
}
