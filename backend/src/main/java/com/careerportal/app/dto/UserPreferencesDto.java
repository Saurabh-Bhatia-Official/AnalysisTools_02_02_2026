package com.careerportal.app.dto;

import com.careerportal.app.model.UserPreferences;
import java.time.LocalDateTime;

public record UserPreferencesDto(
        boolean profilePublic,
        boolean showEmail,
        boolean allowEndorsements,
        boolean emailAlerts,
        boolean jobMatchAlerts,
        boolean weeklyDigest,
        LocalDateTime updatedAt) {

    public static UserPreferencesDto defaults() {
        return new UserPreferencesDto(true, false, true, true, true, false, null);
    }

    public static UserPreferencesDto from(UserPreferences prefs) {
        return new UserPreferencesDto(
                prefs.isProfilePublic(),
                prefs.isShowEmail(),
                prefs.isAllowEndorsements(),
                prefs.isEmailAlerts(),
                prefs.isJobMatchAlerts(),
                prefs.isWeeklyDigest(),
                prefs.getUpdatedAt());
    }
}
