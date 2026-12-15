
package com.careerportal.app.service;

import org.springframework.stereotype.Service;

import java.util.ArrayList;
import java.util.List;
import java.util.regex.Pattern;

@Service
public class SkillExtractionService {

    private static final List<String> TECHNICAL_SKILLS = List.of(
            "Java",
            "Python",
            "C",
            "C++",
            "JavaScript",
            "React",
            "Angular",
            "HTML",
            "CSS",
            "Spring Boot",
            "Spring MVC",
            "Spring Security",
            "Hibernate",
            "JPA",
            "Microservices",
            "REST API",
            "SQL",
            "MySQL",
            "PostgreSQL",
            "Oracle",
            "MongoDB",
            "Redis",
            "Kafka",
            "Docker",
            "Kubernetes",
            "AWS",
            "Azure",
            "Git",
            "Jenkins",
            "Maven",
            "JUnit",
            "Bootstrap",
            "Node.js",
            "Express.js",
            "Flutter",
            "Dart"
    );

    public List<String> extractSkills(String resumeText) {

        List<String> extractedSkills = new ArrayList<>();

        if (resumeText == null || resumeText.isBlank()) {
            return extractedSkills;
        }

        String text = resumeText.toLowerCase();

        for (String skill : TECHNICAL_SKILLS) {

            String regex = "(?<![a-z0-9+#.])"
                    + Pattern.quote(skill.toLowerCase())
                    + "(?![a-z0-9+#.])";

            if (Pattern.compile(regex).matcher(text).find()) {
                extractedSkills.add(skill);
            }
        }

        return extractedSkills;
    }
}
