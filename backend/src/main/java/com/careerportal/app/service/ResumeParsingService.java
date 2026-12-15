
package com.careerportal.app.service;

import com.careerportal.app.dto.ResumeParsedData;
import com.careerportal.app.model.Resume;
import com.careerportal.app.repository.ResumeRepository;

import org.apache.pdfbox.Loader;
import org.apache.pdfbox.text.PDFTextStripper;
import org.apache.poi.xwpf.usermodel.XWPFDocument;

import org.springframework.stereotype.Service;

import java.io.File;
import java.io.FileInputStream;
import java.io.IOException;

import java.util.ArrayList;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Locale;
import java.util.Set;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

@Service
public class ResumeParsingService {

    private final ResumeRepository resumeRepository;

    public ResumeParsingService(ResumeRepository resumeRepository) {
        this.resumeRepository = resumeRepository;
    }

    // 1. Extract resume text
    public String extractResumeText(Long resumeId, Long userId)
            throws IOException {

        Resume resume = resumeRepository
                .findByIdAndUserId(resumeId, userId)
                .orElseThrow(() -> new RuntimeException("Resume not found."));

        File file = new File(resume.getFilePath());

        if (!file.exists() || !file.isFile()) {
            throw new IOException("Resume file not found.");
        }

        String fileName = resume.getOriginalFileName()
                .toLowerCase(Locale.ROOT);

        if (fileName.endsWith(".pdf")) {
            return extractPdfText(file);
        }

        if (fileName.endsWith(".docx")) {
            return extractDocxText(file);
        }

        throw new IllegalArgumentException(
                "Only PDF and DOCX files are supported.");
    }

    // 2. Extract PDF text
    private String extractPdfText(File file) throws IOException {

        try (var document = Loader.loadPDF(file)) {
            PDFTextStripper stripper = new PDFTextStripper();
            return stripper.getText(document);
        }
    }

    // 3. Extract DOCX text, including tables
    private String extractDocxText(File file) throws IOException {

        try (FileInputStream input = new FileInputStream(file);
                XWPFDocument document = new XWPFDocument(input)) {

            StringBuilder text = new StringBuilder();

            document.getParagraphs().forEach(paragraph -> text.append(paragraph.getText()).append("\n"));

            document.getTables().forEach(table -> table.getRows()
                    .forEach(row -> row.getTableCells().forEach(cell -> text.append(cell.getText()).append("\n"))));

            return text.toString();
        }
    }

    // 4. Parse complete resume
    public ResumeParsedData parseResume(Long resumeId, Long userId)
            throws IOException {

        String text = extractResumeText(resumeId, userId);

        ResumeParsedData data = new ResumeParsedData();

        data.setResumeId(resumeId);
        data.setExtractedText(text);

        data.setFullName(extractName(text));
        data.setEmail(extractEmail(text));
        data.setPhone(extractPhone(text));
        data.setAddress(extractAddress(text));
        data.setSummary(extractSummary(text));

        data.setSkills(extractSkills(text));

        String education = extractSection(
                text,
                "education",
                "projects", "skills", "certificates",
                "certifications", "experience", "work experience");

        data.setEducation(education);
        data.setEducationDetails(extractLines(education));
        data.setDegrees(extractEducationEntries(education));
        data.setColleges(extractInstitutionEntries(education));
        data.setCgpa(extractValue(
                text,
                "(?i)\\bCGPA\\s*[:\\-]?\\s*([0-9]+(?:\\.[0-9]+)?)"));

        data.setPercentage(extractValue(
                text,
                "(?i)\\b(?:percentage|percent)\\s*[:\\-]?\\s*([0-9]+(?:\\.[0-9]+)?\\s*%)"));

        data.setPassingYears(extractYears(education));

        String experience = extractSection(
                text,
                "work experience",
                "projects", "skills", "certificates",
                "certifications", "education");

        if ("Not found".equals(experience)) {
            experience = extractSection(
                    text,
                    "experience",
                    "projects", "skills", "certificates",
                    "certifications", "education");
        }

        data.setExperience(experience);

        // Structured project details
        String projectSection = extractSection(
                text,
                "projects",
                "skills", "certificates", "certifications",
                "education", "work experience", "experience",
                "achievements", "languages");

        data.setProjects(extractProjects(projectSection));

        data.setCertifications(extractCertifications(text));

        return data;
    }

    // 5. Extract candidate name
    private String extractName(String text) {

        for (String line : text.split("\\R")) {

            String value = line.trim();

            if (value.isEmpty()) {
                continue;
            }

            if (isMainSectionHeading(value)
                    || value.contains("@")
                    || value.matches(".*\\d{7,}.*")
                    || value.matches("(?i).*(resume|curriculum vitae|cv).*")) {
                continue;
            }

            return value;
        }

        return "Not found";
    }

    // 6. Extract email
    private String extractEmail(String text) {

        Matcher matcher = Pattern.compile(
                "[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}").matcher(text);

        return matcher.find() ? matcher.group() : "Not found";
    }

    // 7. Extract phone number
    private String extractPhone(String text) {

        Matcher matcher = Pattern.compile(
                "(?<!\\d)(?:\\+?\\d{1,3}[\\s.-]?)?" +
                        "(?:\\d[\\s.-]?){9,12}\\d(?!\\d)")
                .matcher(text);

        while (matcher.find()) {

            String number = matcher.group().trim();
            String digits = number.replaceAll("\\D", "");

            if (digits.length() >= 10 && digits.length() <= 13) {
                return number;
            }
        }

        return "Not found";
    }

    // 8. Extract address from contact line
    private String extractAddress(String text) {

        String email = extractEmail(text);
        String phone = extractPhone(text);

        for (String line : text.split("\\R")) {

            boolean containsEmail = !email.equals("Not found")
                    && line.contains(email);

            boolean containsPhone = !phone.equals("Not found")
                    && line.replaceAll("\\D", "")
                            .contains(phone.replaceAll("\\D", ""));

            if (containsEmail || containsPhone) {

                String address = line;

                if (!email.equals("Not found")) {
                    address = address.replace(email, "");
                }

                if (!phone.equals("Not found")) {
                    address = address.replace(phone, "");
                }

                address = address.replaceAll(
                        "[|,;\\s]+", " ").trim();

                if (!address.isEmpty()) {
                    return address;
                }
            }
        }

        return "Not found";
    }

    // 9. Extract summary and remove contact details
    private String extractSummary(String text) {

        String summary = extractSection(
                text,
                "summary",
                "education", "projects", "skills",
                "certificates", "certifications",
                "experience", "work experience");

        if ("Not found".equals(summary)) {
            summary = extractSection(
                    text,
                    "professional summary",
                    "education", "projects", "skills",
                    "certificates", "certifications",
                    "experience", "work experience");
        }

        if ("Not found".equals(summary)) {
            return summary;
        }

        List<String> cleanLines = new ArrayList<>();

        for (String line : summary.split("\\R")) {

            String value = line.trim();

            if (value.isEmpty()) {
                continue;
            }

            if (value.matches(
                    "(?i).*\\b[A-Z0-9._%+-]+@[A-Z0-9.-]+\\.[A-Z]{2,}\\b.*")) {
                continue;
            }

            if (value.matches(".*\\+?\\d[\\d\\s().-]{8,}\\d.*")) {
                continue;
            }

            cleanLines.add(value);
        }

        return cleanLines.isEmpty()
                ? "Not found"
                : String.join("\n", cleanLines);
    }

    // 10. Extract skills
    private List<String> extractSkills(String text) {

        Set<String> skills = new LinkedHashSet<>();
        boolean insideSkillsSection = false;

        for (String line : text.split("\\R")) {

            String value = line.trim();

            if (value.isEmpty()) {
                continue;
            }

            if (isSectionHeading(value, "skills")
                    || isSectionHeading(value, "technical skills")
                    || isSectionHeading(value, "key skills")) {

                insideSkillsSection = true;
                continue;
            }

            if (insideSkillsSection && isMainSectionHeading(value)) {
                insideSkillsSection = false;
            }

            if (isSkillCategoryLine(value)) {

                int colonIndex = value.indexOf(':');

                addSkillItems(
                        value.substring(colonIndex + 1),
                        skills);

            } else if (insideSkillsSection) {
                addSkillItems(value, skills);
            }
        }

        return new ArrayList<>(skills);
    }

    // 11. Clean and add individual skills
    private void addSkillItems(String value, Set<String> skills) {

        String[] items = value.split("[,;|•●▪]+");

        for (String item : items) {

            String skill = item.trim()
                    .replaceAll("^[-*\\s]+", "")
                    .replaceAll("[.,;:]+$", "")
                    .replaceAll("\\s+", " ")
                    .trim();

            if (!skill.isEmpty()) {
                skills.add(skill);
            }
        }
    }

    // 12. Identify skill category lines
    private boolean isSkillCategoryLine(String line) {

        int colonIndex = line.indexOf(':');

        if (colonIndex < 0) {
            return false;
        }

        String label = line.substring(0, colonIndex)
                .toLowerCase(Locale.ROOT);

        return label.contains("programming")
                || label.contains("technical")
                || label.contains("backend")
                || label.contains("frontend")
                || label.contains("database")
                || label.contains("core concept")
                || label.contains("tools")
                || label.contains("platform")
                || label.contains("framework")
                || label.contains("language")
                || label.contains("skill");
    }

    // 13. Extract certifications
    private List<String> extractCertifications(String text) {

        String section = extractSection(
                text,
                "certificates",
                "skills", "technical skills",
                "education", "projects",
                "work experience", "experience",
                "achievements", "languages");

        if ("Not found".equals(section)) {
            section = extractSection(
                    text,
                    "certifications",
                    "skills", "technical skills",
                    "education", "projects",
                    "work experience", "experience",
                    "achievements", "languages");
        }

        List<String> certifications = new ArrayList<>();

        for (String line : extractLines(section)) {

            if (isSkillCategoryLine(line)) {
                break;
            }

            certifications.add(line);
        }

        return certifications;
    }

    // 14. Extract education entries
    private List<String> extractEducationEntries(String education) {

        List<String> entries = new ArrayList<>();

        for (String line : extractLines(education)) {

            if (line.matches(
                    "(?i).*\\b(CGPA|percentage|percent)\\b.*")) {
                continue;
            }

            if (containsYear(line)) {
                entries.add(line);
            }
        }

        return entries;
    }

    // 15. Extract college / institution entries
    private List<String> extractInstitutionEntries(String education) {

        List<String> entries = new ArrayList<>();

        for (String line : extractLines(education)) {

            if (containsYear(line)) {
                continue;
            }

            if (line.matches(
                    "(?i).*\\b(CGPA|percentage|percent)\\b.*")) {
                continue;
            }

            entries.add(line);
        }

        return entries;
    }

    // 16. Extract passing years
    private List<String> extractYears(String text) {

        Set<String> years = new LinkedHashSet<>();

        Matcher matcher = Pattern.compile(
                "\\b(?:19|20)\\d{2}\\s*[-–/]\\s*(?:(?:19|20)?\\d{2})\\b").matcher(text);

        while (matcher.find()) {
            years.add(matcher.group().trim());
        }

        return new ArrayList<>(years);
    }

    private boolean containsYear(String line) {

        return Pattern.compile("\\b(?:19|20)\\d{2}\\b")
                .matcher(line).find();
    }

    // 17. Extract CGPA / percentage
    private String extractValue(String text, String regex) {

        Matcher matcher = Pattern.compile(regex).matcher(text);

        return matcher.find() ? matcher.group(1).trim() : null;
    }

    // 18. Extract non-empty lines
    private List<String> extractLines(String section) {

        List<String> result = new ArrayList<>();

        if (section == null || section.equals("Not found")) {
            return result;
        }

        for (String line : section.split("\\R")) {

            String value = line.trim();

            if (!value.isEmpty()) {
                result.add(value);
            }
        }

        return result;
    }

    // 19. Extract structured projects

    private List<ResumeParsedData.ProjectDetails> extractProjects(
            String projectSection) {

        List<ResumeParsedData.ProjectDetails> projects = new ArrayList<>();

        if (projectSection == null
                || projectSection.equals("Not found")) {
            return projects;
        }

        List<String> lines = extractLines(projectSection);

        if (lines.isEmpty()) {
            return projects;
        }

        String projectName = null;
        String projectDate = null;

        List<String> technologies = new ArrayList<>();
        List<String> descriptionLines = new ArrayList<>();

        // First pass: identify project title and date.
        for (String line : lines) {

            String date = extractProjectDate(line);

            if (date != null) {

                String possibleName = cleanProjectText(
                        removeProjectDate(line));

                if (!possibleName.isEmpty()) {
                    projectName = possibleName;
                    projectDate = date;
                    break;
                }
            }
        }

        // Second pass: identify technologies and description.
        for (int i = 0; i < lines.size(); i++) {

            String line = lines.get(i);

            // Skip the project title and date line.
            if (extractProjectDate(line) != null) {
                continue;
            }

            // The first line is treated as the technology list
            // only when it looks like a short comma-separated list.
            if (i == 0 && looksLikeTechnologyLine(line)) {

                technologies.addAll(
                        extractTechnologyItems(line));

                continue;
            }

            descriptionLines.add(line);
        }

        // Fallback: use a suitable non-description line as title.
        if (projectName == null) {

            for (String line : descriptionLines) {

                if (!looksLikeDescription(line)
                        && line.length() <= 100) {

                    projectName = cleanProjectText(line);
                    descriptionLines.remove(line);
                    break;
                }
            }
        }

        ResumeParsedData.ProjectDetails project = new ResumeParsedData.ProjectDetails();

        project.setProjectName(
                projectName == null ? "Not found" : projectName);

        project.setTechnologies(
                new ArrayList<>(new LinkedHashSet<>(technologies)));

        project.setDescription(
                descriptionLines.isEmpty()
                        ? "Not found"
                        : String.join(" ", descriptionLines));

        project.setProjectDate(
                projectDate == null ? "Not found" : projectDate);

        projects.add(project);

        return projects;
    }

    // 20. Extract project date
    private String extractProjectDate(String line) {

        Matcher matcher = Pattern.compile(
                "(?i)\\b(?:" +
                        "Jan(?:uary)?|Feb(?:ruary)?|Mar(?:ch)?|Apr(?:il)?|" +
                        "May|Jun(?:e)?|Jul(?:y)?|Aug(?:ust)?|" +
                        "Sep(?:tember)?|Oct(?:ober)?|Nov(?:ember)?|" +
                        "Dec(?:ember)?" +
                        ")\\s+\\d{4}\\b" +
                        "|\\b(?:19|20)\\d{2}\\s*[-–/]\\s*(?:(?:19|20)?\\d{2})\\b" +
                        "|\\b(?:19|20)\\d{2}\\b")
                .matcher(line);

        return matcher.find() ? matcher.group().trim() : null;
    }

    // 21. Remove date from project title
    private String removeProjectDate(String line) {

        String result = line.replaceAll(
                "(?i)\\b(?:" +
                        "Jan(?:uary)?|Feb(?:ruary)?|Mar(?:ch)?|Apr(?:il)?|" +
                        "May|Jun(?:e)?|Jul(?:y)?|Aug(?:ust)?|" +
                        "Sep(?:tember)?|Oct(?:ober)?|Nov(?:ember)?|" +
                        "Dec(?:ember)?" +
                        ")\\s+\\d{4}\\b" +
                        "|\\b(?:19|20)\\d{2}\\s*[-–/]\\s*(?:(?:19|20)?\\d{2})\\b" +
                        "|\\b(?:19|20)\\d{2}\\b",
                "");

        return result.replaceAll("[|,;–-]+$", "").trim();
    }

    // 22. Check whether a line looks like a technology list
    private boolean looksLikeTechnologyLine(String line) {

        if (line.length() > 250) {
            return false;
        }

        if (looksLikeDescription(line)) {
            return false;
        }

        return line.contains(",")
                || line.contains("|")
                || line.contains("•");
    }

    // 23. Split technology names
    private List<String> extractTechnologyItems(String line) {

        List<String> result = new ArrayList<>();

        String[] items = line.split("[,;|•●▪]+");

        for (String item : items) {

            String technology = cleanProjectText(item);

            if (!technology.isEmpty()) {
                result.add(technology);
            }
        }

        return result;
    }

    // 24. Identify description-like text
    private boolean looksLikeDescription(String line) {

        String value = line.toLowerCase(Locale.ROOT);

        return value.startsWith("developed ")
                || value.startsWith("designed ")
                || value.startsWith("created ")
                || value.startsWith("implemented ")
                || value.startsWith("built ")
                || value.startsWith("responsible for ")
                || value.startsWith("worked on ")
                || value.startsWith("the project ")
                || value.startsWith("this project ");
    }

    // 25. Clean project text
    private String cleanProjectText(String value) {

        return value.replaceAll("^[\\s•●▪*\\-]+", "")
                .replaceAll("[\\s|,;]+$", "")
                .replaceAll("\\s+", " ")
                .trim();
    }

    // 26. Extract a section between headings
    private String extractSection(
            String text,
            String sectionName,
            String... nextSections) {

        String[] lines = text.split("\\R");

        int start = -1;
        int end = lines.length;

        for (int i = 0; i < lines.length; i++) {

            if (isSectionHeading(lines[i], sectionName)) {
                start = i + 1;
                break;
            }
        }

        if (start == -1) {
            return "Not found";
        }

        for (int i = start; i < lines.length; i++) {

            for (String nextSection : nextSections) {

                if (isSectionHeading(lines[i], nextSection)) {
                    end = i;
                    break;
                }
            }

            if (end != lines.length) {
                break;
            }
        }

        StringBuilder sectionText = new StringBuilder();

        for (int i = start; i < end; i++) {
            sectionText.append(lines[i]).append("\n");
        }

        String result = sectionText.toString().trim();

        return result.isEmpty() ? "Not found" : result;
    }

    // 27. Identify main section headings
    private boolean isMainSectionHeading(String line) {

        String[] headings = {
                "summary", "professional summary", "objective",
                "education", "projects", "experience",
                "work experience", "employment history",
                "certificates", "certifications",
                "achievements", "languages",
                "interests", "references",
                "skills", "technical skills", "key skills"
        };

        for (String heading : headings) {

            if (isSectionHeading(line, heading)) {
                return true;
            }
        }

        return false;
    }

    // 28. Check exact section heading
    private boolean isSectionHeading(String line, String heading) {

        String normalizedLine = line
                .replaceAll("[^a-zA-Z ]", "")
                .trim()
                .replaceAll("\\s+", " ")
                .toLowerCase(Locale.ROOT);

        String normalizedHeading = heading
                .replaceAll("\\s+", " ")
                .trim()
                .toLowerCase(Locale.ROOT);

        return normalizedLine.equals(normalizedHeading);
    }
}
