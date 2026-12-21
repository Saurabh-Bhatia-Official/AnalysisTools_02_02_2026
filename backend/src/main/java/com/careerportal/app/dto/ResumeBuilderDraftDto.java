package com.careerportal.app.dto;

import com.fasterxml.jackson.annotation.JsonIgnore;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

import java.util.List;
import java.util.Objects;

public record ResumeBuilderDraftDto(
        @Size(max = 160) String fullName,
        @Size(max = 160) String targetRole,
        @Email @Size(max = 320) String email,
        @Size(max = 60) String phone,
        @Size(max = 200) String location,
        @Size(max = 12000) String summary,
        @Size(max = 100) List<@NotBlank @Size(max = 100) String> skills,
        @Valid @Size(max = 40) List<@Valid Experience> experiences,
        @Valid @Size(max = 40) List<@Valid Education> education,
        @Valid @Size(max = 40) List<@Valid Project> projects) {

    public ResumeBuilderDraftDto {
        skills = nonNullItems(skills);
        experiences = nonNullItems(experiences);
        education = nonNullItems(education);
        projects = nonNullItems(projects);
    }

    public static ResumeBuilderDraftDto empty() {
        return new ResumeBuilderDraftDto(
                "", "", "", "", "", "", List.of(), List.of(), List.of(),
                List.of());
    }

    @JsonIgnore
    public boolean isEmpty() {
        return !hasText(fullName)
                && !hasText(targetRole)
                && !hasText(email)
                && !hasText(phone)
                && !hasText(location)
                && !hasText(summary)
                && skills.isEmpty()
                && experiences.isEmpty()
                && education.isEmpty()
                && projects.isEmpty();
    }

    private static boolean hasText(String value) {
        return value != null && !value.isBlank();
    }

    private static <T> List<T> nonNullItems(List<T> values) {
        return values == null
                ? List.of()
                : values.stream().filter(Objects::nonNull).toList();
    }

    public record Experience(
            @NotBlank @Size(max = 160) String title,
            @NotBlank @Size(max = 160) String company,
            @NotBlank @Size(max = 100) String period,
            @Size(max = 5000) String description) {
    }

    public record Education(
            @NotBlank @Size(max = 200) String degree,
            @NotBlank @Size(max = 200) String institution,
            @NotBlank @Size(max = 100) String period,
            @Size(max = 100) String grade) {
    }

    public record Project(
            @NotBlank @Size(max = 200) String name,
            @Size(max = 160) String role,
            @Size(max = 100) String period,
            @Size(max = 5000) String description,
            @Size(max = 30) List<@NotBlank @Size(max = 100) String> technologies) {

        public Project {
            technologies = nonNullItems(technologies);
        }
    }
}
