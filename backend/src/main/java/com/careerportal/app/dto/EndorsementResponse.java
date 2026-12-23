package com.careerportal.app.dto;

import com.careerportal.app.model.Endorsement;
import java.time.LocalDateTime;

public record EndorsementResponse(
        Long id,
        Long candidateId,
        String candidateName,
        Long authorId,
        String authorName,
        String authorRole,
        String skill,
        String relationship,
        String comment,
        LocalDateTime createdAt) {

    public static EndorsementResponse from(Endorsement endorsement) {
        return new EndorsementResponse(
                endorsement.getId(),
                endorsement.getCandidate().getId(),
                endorsement.getCandidate().getName(),
                endorsement.getAuthor().getId(),
                endorsement.getAuthor().getName(),
                endorsement.getAuthor().getRole().name(),
                endorsement.getSkill(),
                endorsement.getRelationship(),
                endorsement.getComment(),
                endorsement.getCreatedAt());
    }
}
