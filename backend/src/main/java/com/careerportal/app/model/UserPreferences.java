package com.careerportal.app.model;

import jakarta.persistence.*;
import java.time.LocalDateTime;

@Entity
@Table(name = "user_preferences")
public class UserPreferences {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @OneToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "user_id", nullable = false, unique = true)
    private User user;

    @Column(name = "profile_public", nullable = false)
    private boolean profilePublic = true;

    @Column(name = "show_email", nullable = false)
    private boolean showEmail = false;

    @Column(name = "allow_endorsements", nullable = false)
    private boolean allowEndorsements = true;

    @Column(name = "email_alerts", nullable = false)
    private boolean emailAlerts = true;

    @Column(name = "job_match_alerts", nullable = false)
    private boolean jobMatchAlerts = true;

    @Column(name = "weekly_digest", nullable = false)
    private boolean weeklyDigest = false;

    @Column(name = "push_enabled", nullable = false)
    private boolean pushEnabled = true;

    @Column(name = "updated_at", nullable = false)
    private LocalDateTime updatedAt;

    @PrePersist
    @PreUpdate
    void touch() {
        updatedAt = LocalDateTime.now();
    }

    public Long getId() { return id; }
    public User getUser() { return user; }
    public void setUser(User user) { this.user = user; }
    public boolean isProfilePublic() { return profilePublic; }
    public void setProfilePublic(boolean profilePublic) { this.profilePublic = profilePublic; }
    public boolean isShowEmail() { return showEmail; }
    public void setShowEmail(boolean showEmail) { this.showEmail = showEmail; }
    public boolean isAllowEndorsements() { return allowEndorsements; }
    public void setAllowEndorsements(boolean allowEndorsements) { this.allowEndorsements = allowEndorsements; }
    public boolean isEmailAlerts() { return emailAlerts; }
    public void setEmailAlerts(boolean emailAlerts) { this.emailAlerts = emailAlerts; }
    public boolean isJobMatchAlerts() { return jobMatchAlerts; }
    public void setJobMatchAlerts(boolean jobMatchAlerts) { this.jobMatchAlerts = jobMatchAlerts; }
    public boolean isWeeklyDigest() { return weeklyDigest; }
    public void setWeeklyDigest(boolean weeklyDigest) { this.weeklyDigest = weeklyDigest; }
    public boolean isPushEnabled() { return pushEnabled; }
    public void setPushEnabled(boolean pushEnabled) { this.pushEnabled = pushEnabled; }
    public LocalDateTime getUpdatedAt() { return updatedAt; }
}
