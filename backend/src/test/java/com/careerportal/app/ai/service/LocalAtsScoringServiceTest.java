package com.careerportal.app.ai.service;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.Test;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

class LocalAtsScoringServiceTest {
    private final ObjectMapper mapper = new ObjectMapper();
    private final LocalAtsScoringService scorer = new LocalAtsScoringService(mapper);

    @Test
    void returnsBoundedRoleAwareTfIdfScoreAndKeywordGaps() throws Exception {
        var result = scorer.analyze("Java Spring backend engineer experience projects\nSkills",
                "Java Spring backend engineer Kafka cloud distributed systems", "Backend Engineer", "COMPLETE");
        JsonNode payload = mapper.readTree(result.getResult());

        assertEquals("LOCAL_TFIDF", result.getProvider());
        assertTrue(payload.path("atsScore").asInt() >= 0);
        assertTrue(payload.path("atsScore").asInt() <= 100);
        assertTrue(payload.path("matchedKeywords").toString().contains("java"));
        assertTrue(payload.path("missingSkills").toString().contains("kafka"));
    }
}
