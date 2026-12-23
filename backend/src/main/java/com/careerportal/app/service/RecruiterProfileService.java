package com.careerportal.app.service;

import com.careerportal.app.dto.RecruiterProfileRequest;
import com.careerportal.app.dto.RecruiterProfileResponse;
import com.careerportal.app.model.RecruiterProfileDetails;
import com.careerportal.app.model.Role;
import com.careerportal.app.model.User;
import com.careerportal.app.repository.JobRepository;
import com.careerportal.app.repository.RecruiterProfileRepository;
import com.careerportal.app.repository.UserRepository;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

@Service
public class RecruiterProfileService {
    private final UserRepository users;
    private final RecruiterProfileRepository profiles;
    private final JobRepository jobs;

    public RecruiterProfileService(UserRepository users,
            RecruiterProfileRepository profiles,
            JobRepository jobs) {
        this.users = users;
        this.profiles = profiles;
        this.jobs = jobs;
    }

    @Transactional(readOnly = true)
    public RecruiterProfileResponse getMyProfile(String email) {
        User recruiter = requireAdmin(email);
        RecruiterProfileDetails details = profiles.findByUserId(recruiter.getId()).orElse(null);
        long posted = jobs.countByCreatedById(recruiter.getId());
        return RecruiterProfileResponse.from(recruiter, details, posted, true);
    }

    @Transactional
    public RecruiterProfileResponse updateMyProfile(String email, RecruiterProfileRequest request) {
        User recruiter = requireAdmin(email);
        recruiter.setName(request.fullName().trim());
        users.save(recruiter);

        RecruiterProfileDetails details = profiles.findByUserId(recruiter.getId())
                .orElseGet(() -> {
                    RecruiterProfileDetails fresh = new RecruiterProfileDetails();
                    fresh.setUser(recruiter);
                    return fresh;
                });
        details.setCompanyName(clean(request.companyName()));
        details.setTitle(clean(request.title()));
        details.setDepartment(clean(request.department()));
        details.setLocation(clean(request.location()));
        details.setWebsite(clean(request.website()));
        details.setPhone(clean(request.phone()));
        details.setBio(clean(request.bio()));
        RecruiterProfileDetails saved = profiles.save(details);
        return RecruiterProfileResponse.from(recruiter, saved, jobs.countByCreatedById(recruiter.getId()), true);
    }

    @Transactional(readOnly = true)
    public RecruiterProfileResponse getPublicProfile(Long recruiterId, String viewerEmail) {
        User recruiter = users.findById(recruiterId)
                .filter(user -> user.getRole() == Role.ADMIN)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND, "Recruiter profile not found."));
        boolean includeContact = viewerEmail != null && viewerEmail.equalsIgnoreCase(recruiter.getEmail());
        RecruiterProfileDetails details = profiles.findByUserId(recruiter.getId()).orElse(null);
        return RecruiterProfileResponse.from(recruiter, details, jobs.countByCreatedById(recruiter.getId()), includeContact);
    }

    private User requireAdmin(String email) {
        User user = users.findByEmail(email)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.UNAUTHORIZED, "Authentication required."));
        if (user.getRole() != Role.ADMIN) {
            throw new ResponseStatusException(
                    HttpStatus.FORBIDDEN, "Only recruiter/admin accounts can manage recruiter profiles.");
        }
        return user;
    }

    private String clean(String value) {
        return value == null || value.isBlank() ? null : value.trim();
    }
}
