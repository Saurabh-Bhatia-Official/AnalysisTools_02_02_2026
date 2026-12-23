package com.careerportal.app.ai.service;

import com.careerportal.app.ai.dto.AIAnalysisResponse;
import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.ObjectMapper;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Comparator;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;
import java.util.regex.Pattern;
import org.springframework.stereotype.Service;

@Service
public class LocalAtsScoringService {
    private static final Pattern TOKEN = Pattern.compile("[a-z][a-z0-9+#.]{1,}");
    private static final Set<String> STOP_WORDS = Set.of("about", "above", "after", "again", "also", "and", "are", "been", "being", "below", "between", "both", "could", "from", "have", "into", "more", "most", "other", "over", "such", "than", "that", "their", "there", "these", "they", "this", "those", "through", "under", "using", "very", "were", "what", "when", "where", "which", "while", "with", "would", "your", "will", "you", "the", "for", "but", "not", "all", "any", "can", "our", "was", "who", "how", "job", "role", "work", "team", "years", "year", "experience", "required", "preferred", "skills", "candidate", "ability", "must", "should");
    private final ObjectMapper mapper;

    public LocalAtsScoringService(ObjectMapper mapper) { this.mapper = mapper; }

    public AIAnalysisResponse analyze(String resumeText, String jobDescription,
            String jobTitle, String analysisType) {
        Map<String, Integer> resume = frequencies(resumeText);
        Map<String, Integer> job = frequencies(jobDescription);
        Set<String> matched = new HashSet<>(resume.keySet());
        matched.retainAll(job.keySet());
        List<String> missing = job.keySet().stream().filter(term -> !resume.containsKey(term))
                .sorted(Comparator.comparingInt((String term) -> job.get(term)).reversed().thenComparing(term -> term))
                .limit(20).toList();
        double cosine = cosine(resume, job);
        double coverage = job.isEmpty() ? 0 : matched.size() * 1.0 / job.size();
        Set<String> roleTerms = frequencies(jobTitle).keySet();
        double roleFit = roleTerms.isEmpty() ? 0 : roleTerms.stream().filter(resume::containsKey).count() * 1.0 / roleTerms.size();
        double score;
        if (job.isEmpty()) {
            long sectionCount = Arrays.stream(new String[] {"education", "experience", "skills", "projects"})
                    .filter(section -> resumeText != null && resumeText.toLowerCase(Locale.ROOT).contains(section)).count();
            score = Math.min(100, 30 + Math.min(30, resumeText == null ? 0 : resumeText.length() / 250.0)
                    + sectionCount * 10 + Math.min(10, resume.size() / 5.0));
        } else {
            double denominator = roleTerms.isEmpty() ? 0.9 : 1.0;
            score = (cosine * 55 + coverage * 35 + (roleTerms.isEmpty() ? 0 : roleFit * 10)) / denominator;
        }
        int atsScore = (int) Math.round(Math.max(0, Math.min(100, score)));
        List<String> matchedTerms = job.keySet().stream().filter(resume::containsKey)
                .sorted(Comparator.comparingInt((String term) -> job.get(term)).reversed())
                .limit(20).toList();
        List<String> strengths = matchedTerms.isEmpty()
                ? List.of("Resume text was extracted and evaluated locally.")
                : List.of("Relevant job keywords found: " + String.join(", ", matchedTerms));
        List<String> suggestions = missing.isEmpty()
                ? List.of("Keep the resume tailored to the role and make relevant outcomes easy to scan.")
                : List.of("Add relevant evidence for these job terms where accurate: " + String.join(", ", missing));
        Map<String, Object> result = new LinkedHashMap<>();
        result.put("analysisType", analysisType == null ? "COMPLETE" : analysisType);
        result.put("atsScore", atsScore);
        result.put("technicalSkillsScore", Math.round(coverage * 100));
        result.put("experienceMatchScore", Math.round((cosine * 100)));
        result.put("formattingScore", formattingScore(resumeText));
        result.put("keywordDensityScore", Math.round(coverage * 100));
        result.put("matchedKeywords", matchedTerms);
        result.put("scoreExplanation", job.isEmpty()
                ? "Local structural and keyword estimate; provide a job description for role-specific TF-IDF scoring."
                : "TF-IDF cosine similarity, job keyword coverage, and role title alignment were combined into a 0-100 score.");
        result.put("strengths", strengths);
        result.put("weaknesses", missing.isEmpty() ? List.of() : List.of("Several job-description terms are not present in the resume."));
        result.put("missingSkills", missing);
        result.put("suggestions", suggestions);
        result.put("summary", "Local ATS estimate: " + atsScore + "%. " + matched.size()
                + " of " + job.size() + " unique job-description terms matched.");
        try {
            return new AIAnalysisResponse("LOCAL_TFIDF", "tfidf-cosine-v1", mapper.writeValueAsString(result));
        } catch (JsonProcessingException exception) {
            throw new IllegalStateException("Local ATS result could not be serialized.", exception);
        }
    }

    private Map<String, Integer> frequencies(String text) {
        Map<String, Integer> result = new LinkedHashMap<>();
        if (text == null || text.isBlank()) return result;
        var matcher = TOKEN.matcher(text.toLowerCase(Locale.ROOT));
        while (matcher.find()) {
            String term = matcher.group();
            if (!STOP_WORDS.contains(term) && term.length() > 1) result.merge(term, 1, Integer::sum);
        }
        return result;
    }

    private double cosine(Map<String, Integer> first, Map<String, Integer> second) {
        if (first.isEmpty() || second.isEmpty()) return 0;
        Set<String> terms = new HashSet<>(first.keySet());
        terms.addAll(second.keySet());
        int documentCount = 2;
        Map<String, Double> left = new LinkedHashMap<>();
        Map<String, Double> right = new LinkedHashMap<>();
        for (String term : terms) {
            int frequency = (first.containsKey(term) ? 1 : 0) + (second.containsKey(term) ? 1 : 0);
            double idf = Math.log((documentCount + 1.0) / (frequency + 1.0)) + 1.0;
            left.put(term, first.getOrDefault(term, 0) * idf);
            right.put(term, second.getOrDefault(term, 0) * idf);
        }
        double dot = 0, leftNorm = 0, rightNorm = 0;
        for (String term : terms) {
            double l = left.get(term), r = right.get(term);
            dot += l * r; leftNorm += l * l; rightNorm += r * r;
        }
        return leftNorm == 0 || rightNorm == 0 ? 0 : Math.max(0, Math.min(1, dot / (Math.sqrt(leftNorm) * Math.sqrt(rightNorm))));
    }

    private int formattingScore(String text) {
        if (text == null || text.isBlank()) return 0;
        String lower = text.toLowerCase(Locale.ROOT);
        int sections = (int) Arrays.stream(new String[] {"education", "experience", "skills", "projects", "summary"})
                .filter(lower::contains).count();
        return Math.min(100, 35 + sections * 10 + (text.contains("\n") ? 10 : 0));
    }
}
