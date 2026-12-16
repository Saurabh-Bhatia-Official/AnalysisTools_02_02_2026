
package com.careerportal.app.ai.service;

import com.careerportal.app.ai.dto.AIAnalysisResponse;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;

import org.apache.pdfbox.pdmodel.PDDocument;
import org.apache.pdfbox.pdmodel.PDPage;
import org.apache.pdfbox.pdmodel.PDPageContentStream;
import org.apache.pdfbox.pdmodel.font.PDType1Font;
import org.apache.pdfbox.pdmodel.font.Standard14Fonts;

import org.springframework.stereotype.Service;

import java.io.ByteArrayOutputStream;
import java.io.IOException;

@Service
public class AIAnalysisPdfService {

    private final ObjectMapper objectMapper;

    public AIAnalysisPdfService(ObjectMapper objectMapper) {
        this.objectMapper = objectMapper;
    }

    public byte[] generatePdf(AIAnalysisResponse response)
            throws IOException {

        try (PDDocument document = new PDDocument();
             ByteArrayOutputStream output = new ByteArrayOutputStream()) {

            PdfWriter writer = new PdfWriter(document);

            // Report title
            writer.heading("AI RESUME ANALYSIS REPORT", 18);
            writer.paragraph("Provider: " + response.getProvider());
            writer.paragraph("AI Model: " + response.getModel());
            writer.space();

            // Parse Gemini JSON result
            JsonNode result = objectMapper.readTree(response.getResult());

            // ATS Score
            writer.heading("1. ATS SCORE", 14);
            writer.heading(
                    result.path("atsScore").asText("N/A") + " / 100",
                    20
            );

            writer.paragraph(
                    result.path("scoreExplanation").asText("Not available")
            );

            // Strengths
            writer.heading("2. RESUME STRENGTHS", 14);
            writer.list(result.path("strengths"));

            // Weaknesses
            writer.heading("3. RESUME WEAKNESSES", 14);
            writer.list(result.path("weaknesses"));

            // Missing skills
            writer.heading("4. MISSING SKILLS", 14);
            writer.list(result.path("missingSkills"));

            // Suggestions
            writer.heading("5. IMPROVEMENT SUGGESTIONS", 14);
            writer.list(result.path("suggestions"));

            // Summary
            writer.heading("6. FINAL SUMMARY", 14);
            writer.paragraph(
                    result.path("summary").asText("Not available")
            );

            writer.close();

            document.save(output);
            return output.toByteArray();
        }
    }

    private static class PdfWriter {

        private final PDDocument document;
        private PDPageContentStream content;
        private float y;

        private final PDType1Font regular =
                new PDType1Font(Standard14Fonts.FontName.HELVETICA);

        private final PDType1Font bold =
                new PDType1Font(Standard14Fonts.FontName.HELVETICA_BOLD);

        PdfWriter(PDDocument document) throws IOException {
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

        void heading(String text, int size) throws IOException {

            checkSpace();

            content.beginText();
            content.setFont(bold, size);
            content.newLineAtOffset(50, y);
            content.showText(clean(text));
            content.endText();

            y -= size + 15;
        }

        void paragraph(String text) throws IOException {
            writeWrapped(text, regular, 10);
        }

        void list(JsonNode items) throws IOException {

            if (items == null || !items.isArray() || items.isEmpty()) {
                paragraph("No information available.");
                return;
            }

            for (JsonNode item : items) {
                String text;
                if (item.isObject()) {
                    String title = item.path("title").asText(
                            item.path("name").asText(""));
                    String description = item.path("description").asText("");
                    text = description.isBlank()
                            ? title
                            : title.isBlank()
                                    ? description
                                    : title + ": " + description;
                } else {
                    text = item.asText("");
                }
                if (!text.isBlank()) {
                    writeWrapped("- " + text, regular, 10);
                }
            }

            space();
        }

        void space() {
            y -= 10;
        }

        private void writeWrapped(
                String text,
                PDType1Font font,
                int fontSize) throws IOException {

            if (text == null || text.isBlank()) {
                return;
            }

            String[] words = clean(text).split("\\s+");
            StringBuilder line = new StringBuilder();

            for (String word : words) {

                String testLine = line.isEmpty()
                        ? word
                        : line + " " + word;

                float width =
                        font.getStringWidth(testLine) / 1000 * fontSize;

                if (width > 490 && !line.isEmpty()) {
                    writeLine(line.toString(), font, fontSize);
                    line = new StringBuilder(word);
                } else {
                    line = new StringBuilder(testLine);
                }
            }

            if (!line.isEmpty()) {
                writeLine(line.toString(), font, fontSize);
            }

            y -= 5;
        }

        private void writeLine(
                String text,
                PDType1Font font,
                int fontSize) throws IOException {

            checkSpace();

            content.beginText();
            content.setFont(font, fontSize);
            content.newLineAtOffset(50, y);
            content.showText(text);
            content.endText();

            y -= 15;
        }

        private String clean(String text) {

            return text
                    .replaceAll("[^\\x20-\\x7E]", " ")
                    .replaceAll("\\s+", " ")
                    .trim();
        }

        void close() throws IOException {
            if (content != null) {
                content.close();
            }
        }
    }
}
