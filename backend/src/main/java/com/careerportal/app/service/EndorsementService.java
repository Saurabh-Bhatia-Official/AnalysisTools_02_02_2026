package com.careerportal.app.service;

import com.careerportal.app.dto.EndorsementRequest;
import com.careerportal.app.dto.EndorsementResponse;
import com.careerportal.app.model.Endorsement;
import com.careerportal.app.model.Role;
import com.careerportal.app.model.User;
import com.careerportal.app.model.UserPreferences;
import com.careerportal.app.repository.EndorsementRepository;
import com.careerportal.app.repository.UserPreferencesRepository;
import com.careerportal.app.repository.UserRepository;
import java.util.List;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

@Service
public class EndorsementService {
    private final EndorsementRepository endorsements;
    private final UserRepository users;
    private final UserPreferencesRepository preferences;

    public EndorsementService(EndorsementRepository endorsements,
            UserRepository users,
            UserPreferencesRepository preferences) {
        this.endorsements = endorsements;
        this.users = users;
        this.preferences = preferences;
    }

    @Transactional
    public EndorsementResponse submit(String authorEmail, EndorsementRequest request) {
        User author = requireUser(authorEmail);
        User candidate = users.findById(request.candidateId())
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND, "Candidate not found."));
        if (candidate.getRole() != Role.CANDIDATE) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST, "Endorsements can only be submitted for candidates.");
        }
        if (author.getId().equals(candidate.getId())) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST, "You cannot endorse yourself.");
        }
        boolean allowed = preferences.findByUserId(candidate.getId())
                .map(UserPreferences::isAllowEndorsements)
                .orElse(true);
        if (!allowed) {
            throw new ResponseStatusException(
                    HttpStatus.FORBIDDEN, "This candidate has disabled endorsements.");
        }

        Endorsement endorsement = new Endorsement();
        endorsement.setAuthor(author);
        endorsement.setCandidate(candidate);
        endorsement.setSkill(request.skill().trim());
        endorsement.setRelationship(
                request.relationship() == null || request.relationship().isBlank()
                        ? null : request.relationship().trim());
        endorsement.setComment(request.comment().trim());
        return EndorsementResponse.from(endorsements.save(endorsement));
    }

    @Transactional(readOnly = true)
    public List<EndorsementResponse> listForCandidate(Long candidateId) {
        if (!users.existsById(candidateId)) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Candidate not found.");
        }
        return endorsements.findByCandidateIdOrderByCreatedAtDescIdDesc(candidateId)
                .stream().map(EndorsementResponse::from).toList();
    }

    @Transactional(readOnly = true)
    public List<EndorsementResponse> listMine(String email) {
        User user = requireUser(email);
        return endorsements.findByCandidateIdOrderByCreatedAtDescIdDesc(user.getId())
                .stream().map(EndorsementResponse::from).toList();
    }

    @Transactional
    public void delete(Long endorsementId, String email) {
        User user = requireUser(email);
        Endorsement endorsement = endorsements.findById(endorsementId)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND, "Endorsement not found."));
        boolean isAuthor = endorsement.getAuthor().getId().equals(user.getId());
        boolean isRecipient = endorsement.getCandidate().getId().equals(user.getId());
        boolean isAdmin = user.getRole() == Role.ADMIN;
        if (!isAuthor && !isRecipient && !isAdmin) {
            throw new ResponseStatusException(
                    HttpStatus.FORBIDDEN, "You cannot delete this endorsement.");
        }
        endorsements.delete(endorsement);
    }

    private User requireUser(String email) {
        return users.findByEmail(email)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.UNAUTHORIZED, "Authentication required."));
    }
}
