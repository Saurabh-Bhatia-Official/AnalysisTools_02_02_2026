
package com.careerportal.app.service;

import com.careerportal.app.model.Resume;

import org.apache.pdfbox.Loader;
import org.apache.pdfbox.pdmodel.PDDocument;
import org.apache.pdfbox.text.PDFTextStripper;
import org.apache.poi.xwpf.usermodel.XWPFDocument;
import org.apache.poi.xwpf.usermodel.XWPFParagraph;
import org.apache.poi.xwpf.usermodel.XWPFTable;

import org.springframework.stereotype.Service;

import java.io.InputStream;
import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;

@Service
public class ResumeTextExtractionService {

    public String extractText(Resume resume) throws IOException {

        if (resume == null || resume.getFilePath() == null) {
            throw new IllegalArgumentException("Resume not found.");
        }

        Path filePath = Paths.get(resume.getFilePath())
                .toAbsolutePath()
                .normalize();

        if (!Files.exists(filePath) || !Files.isRegularFile(filePath)) {
            throw new IOException("Resume file not found.");
        }

        String fileName = resume.getOriginalFileName()
                .toLowerCase();

        if (fileName.endsWith(".pdf")) {
            return extractPdfText(filePath);
        }

        if (fileName.endsWith(".docx")) {
            return extractDocxText(filePath);
        }

        throw new IllegalArgumentException(
                "Only PDF and DOCX files are supported.");
    }

    private String extractPdfText(Path filePath) throws IOException {

        try (PDDocument document = Loader.loadPDF(filePath.toFile())) {

            PDFTextStripper stripper = new PDFTextStripper();

            return stripper.getText(document);
        }
    }

    private String extractDocxText(Path filePath) throws IOException {

        StringBuilder text = new StringBuilder();

        try (InputStream inputStream = Files.newInputStream(filePath);
             XWPFDocument document = new XWPFDocument(inputStream)) {

            for (XWPFParagraph paragraph : document.getParagraphs()) {
                text.append(paragraph.getText()).append("\n");
            }

            for (XWPFTable table : document.getTables()) {
                table.getRows().forEach(row ->
                    row.getTableCells().forEach(cell ->
                        text.append(cell.getText()).append(" ")
                    )
                );
            }
        }

        return text.toString();
    }
}
