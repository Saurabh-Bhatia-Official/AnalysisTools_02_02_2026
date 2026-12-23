package com.careerportal.app.service;

import com.careerportal.app.dto.UserPreferencesDto;
import com.careerportal.app.model.User;
import com.careerportal.app.model.UserPreferences;
import com.careerportal.app.repository.UserPreferencesRepository;
import com.careerportal.app.repository.UserRepository;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

@Service
public class UserPreferencesService {
    private final UserPreferencesRepository preferences;
    private final UserRepository users;

    public UserPreferencesService(UserPreferencesRepository preferences, UserRepository users) {
        this.preferences = preferences;
        this.users = users;
    }

    @Transactional(readOnly = true)
    public UserPreferencesDto getForUser(String email) {
        User user = requireUser(email);
        return preferences.findByUserId(user.getId())
                .map(UserPreferencesDto::from)
                .orElseGet(UserPreferencesDto::defaults);
    }

    @Transactional
    public UserPreferencesDto updateForUser(String email, UserPreferencesDto request) {
        User user = requireUser(email);
        UserPreferences entity = preferences.findByUserId(user.getId())
                .orElseGet(() -> {
                    UserPreferences fresh = new UserPreferences();
                    fresh.setUser(user);
                    return fresh;
                });
        entity.setProfilePublic(request.profilePublic());
        entity.setShowEmail(request.showEmail());
        entity.setAllowEndorsements(request.allowEndorsements());
        entity.setEmailAlerts(request.emailAlerts());
        entity.setJobMatchAlerts(request.jobMatchAlerts());
        entity.setWeeklyDigest(request.weeklyDigest());
        entity.setPushEnabled(request.pushEnabled());
        return UserPreferencesDto.from(preferences.save(entity));
    }

    @Transactional(readOnly = true)
    public boolean isEmailAlertsEnabled(Long userId) {
        return preferences.findByUserId(userId)
                .map(UserPreferences::isEmailAlerts)
                .orElse(true);
    }

    @Transactional(readOnly = true)
    public boolean isPushEnabled(Long userId) {
        return preferences.findByUserId(userId)
                .map(UserPreferences::isPushEnabled)
                .orElse(true);
    }

    private User requireUser(String email) {
        return users.findByEmail(email)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.UNAUTHORIZED, "Authentication required."));
    }
}
