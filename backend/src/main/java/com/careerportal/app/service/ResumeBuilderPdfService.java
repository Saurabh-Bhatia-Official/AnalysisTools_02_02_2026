package com.careerportal.app.service;

import com.careerportal.app.dto.ResumeBuilderDraftDto;
import com.careerportal.app.dto.ResumeBuilderDraftDto.Education;
import com.careerportal.app.dto.ResumeBuilderDraftDto.Experience;
import com.careerportal.app.dto.ResumeBuilderDraftDto.Project;
import org.apache.pdfbox.pdmodel.PDDocument;
import org.apache.pdfbox.pdmodel.PDPage;
import org.apache.pdfbox.pdmodel.PDPageContentStream;
import org.apache.pdfbox.pdmodel.font.PDType1Font;
import org.apache.pdfbox.pdmodel.font.Standard14Fonts;
import org.springframework.stereotype.Service;

import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.util.stream.Collectors;

@Service
public class ResumeBuilderPdfService {

    public byte[] generatePdf(ResumeBuilderDraftDto draft) throws IOException {
        try (PDDocument document = new PDDocument();
             ByteArrayOutputStream output = new ByteArrayOutputStream()) {
            PdfWriter writer = new PdfWriter(document);
            writer.heading(draft.fullName(), 22);
            writer.paragraph(draft.targetRole());
            writer.paragraph(
                    java.util.stream.Stream.of(
                                    draft.email(),
                                    draft.phone(),
                                    draft.location())
                            .filter(ResumeBuilderPdfService::hasText)
                            .map(String::trim)
                            .collect(Collectors.joining(" | ")));

            if (hasText(draft.summary())) {
                writer.section("PROFESSIONAL SUMMARY");
                writer.paragraph(draft.summary());
            }
            if (!draft.skills().isEmpty()) {
                writer.section("SKILLS");
                writer.paragraph(String.join(", ", draft.skills()));
            }
            if (!draft.experiences().isEmpty()) {
                writer.section("EXPERIENCE");
                for (Experience experience : draft.experiences()) {
                    writer.heading(
                            experience.title() + " | " + experience.company(),
                            12);
                    writer.paragraph(experience.period());
                    writer.paragraph(experience.description());
                }
            }
            if (!draft.education().isEmpty()) {
                writer.section("EDUCATION");
                for (Education education : draft.education()) {
                    writer.heading(
                            education.degree() + " | " + education.institution(),
                            12);
                    writer.paragraph(education.period());
                    writer.paragraph(education.grade());
                }
            }
            if (!draft.projects().isEmpty()) {
                writer.section("PROJECTS");
                for (Project project : draft.projects()) {
                    writer.heading(project.name(), 12);
                    writer.paragraph(project.role());
                    writer.paragraph(project.period());
                    writer.paragraph(project.description());
                    if (!project.technologies().isEmpty()) {
                        writer.paragraph(
                                "Technologies: "
                                        + String.join(", ", project.technologies()));
                    }
                }
            }
            writer.close();
            document.save(output);
            return output.toByteArray();
        }
    }

    private static boolean hasText(String value) {
        return value != null && !value.isBlank();
    }

    private static class PdfWriter {

        private final PDDocument document;
        private final PDType1Font regular =
                new PDType1Font(Standard14Fonts.FontName.HELVETICA);
        private final PDType1Font bold =
                new PDType1Font(Standard14Fonts.FontName.HELVETICA_BOLD);
        private PDPageContentStream content;
        private float y;

        private PdfWriter(PDDocument document) throws IOException {
            this.document = document;
            newPage();
        }

        private void newPage() throws IOException {
            if (content != null) {
                content.close();
            }
            PDPage page = new PDPage();
            document.addPage(page);
            content = new PDPageContentStream(document, page);
            y = 750;
        }

        private void checkSpace() throws IOException {
            if (y < 60) {
                newPage();
            }
        }

        private void section(String title) throws IOException {
            checkSpace();
            y -= 4;
            heading(title, 14);
        }

        private void heading(String text, int fontSize) throws IOException {
            if (!hasText(text)) {
                return;
            }
            checkSpace();
            content.beginText();
            content.setFont(bold, fontSize);
            content.newLineAtOffset(50, y);
            content.showText(clean(text));
            content.endText();
            y -= fontSize + 10;
        }

        private void paragraph(String text) throws IOException {
            if (text == null || text.isBlank()) {
                return;
            }
            for (String paragraph : text.split("\\R")) {
                writeWrapped(paragraph, regular, 10);
            }
        }

        private void writeWrapped(String text, PDType1Font font, int fontSize)
                throws IOException {
            StringBuilder line = new StringBuilder();
            for (String word : clean(text).split("\\s+")) {
                String candidate = line.isEmpty()
                        ? word
                        : line + " " + word;
                float width = font.getStringWidth(candidate) / 1000 * fontSize;
                if (width > 490 && !line.isEmpty()) {
                    writeLine(line.toString(), font, fontSize);
                    line = new StringBuilder(word);
                } else {
                    line = new StringBuilder(candidate);
                }
            }
            if (!line.isEmpty()) {
                writeLine(line.toString(), font, fontSize);
            }
            y -= 4;
        }

        private void writeLine(String text, PDType1Font font, int fontSize)
                throws IOException {
            checkSpace();
            content.beginText();
            content.setFont(font, fontSize);
            content.newLineAtOffset(50, y);
            content.showText(text);
            content.endText();
            y -= 14;
        }

        private String clean(String text) {
            return text.replaceAll("[^\\x20-\\x7E]", " ")
                    .replaceAll("\\s+", " ")
                    .trim();
        }

        private void close() throws IOException {
            if (content != null) {
                content.close();
                content = null;
            }
        }
    }
}
