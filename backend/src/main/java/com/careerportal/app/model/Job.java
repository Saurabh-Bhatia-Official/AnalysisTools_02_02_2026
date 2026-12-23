
package com.careerportal.app.model;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import jakarta.persistence.*;
import java.time.LocalDateTime;

@Entity
@Table(name = "jobs", indexes = {
        @Index(name = "idx_jobs_status_published_at", columnList = "status, published_at"),
        @Index(name = "idx_jobs_moderation_expiry", columnList = "moderation_status, expires_at")
})
public class Job {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    private String title;

    @Column(columnDefinition = "TEXT")
    private String description;

    private String companyName;
    private String location;
    private String employmentType;
    private String experienceLevel;

    private Double salaryMin;
    private Double salaryMax;

    private String requiredSkills;

    private LocalDateTime createdAt;
    private LocalDateTime updatedAt;
    private LocalDateTime publishedAt;

    private LocalDateTime expiresAt;

    @Enumerated(EnumType.STRING)
    @Column(length = 20)
    private JobStatus status = JobStatus.DRAFT;

    @Enumerated(EnumType.STRING)
    @Column(name = "moderation_status", nullable = false,
            columnDefinition = "varchar(24) default 'APPROVED'")
    private JobModerationStatus moderationStatus = JobModerationStatus.APPROVED;

    // Temporary compatibility with existing API
    private boolean published = false;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "created_by", nullable = false)
    @JsonIgnoreProperties({
        "hibernateLazyInitializer",
        "handler",
        "password"
    })
    private User createdBy;

    @PrePersist
    public void onCreate() {
        createdAt = LocalDateTime.now();
        updatedAt = createdAt;
        if (status == JobStatus.PUBLISHED && publishedAt == null) {
            publishedAt = createdAt;
        }
    }

    @PreUpdate
    public void onUpdate() {
        updatedAt = LocalDateTime.now();
    }

    public Long getId() {
        return id;
    }

    public void setId(Long id) {
        this.id = id;
    }

    public String getTitle() {
        return title;
    }

    public void setTitle(String title) {
        this.title = title;
    }

    public String getDescription() {
        return description;
    }

    public void setDescription(String description) {
        this.description = description;
    }

    public String getCompanyName() {
        return companyName;
    }

    public void setCompanyName(String companyName) {
        this.companyName = companyName;
    }

    public String getLocation() {
        return location;
    }

    public void setLocation(String location) {
        this.location = location;
    }

    public String getEmploymentType() {
        return employmentType;
    }

    public void setEmploymentType(String employmentType) {
        this.employmentType = employmentType;
    }

    public String getExperienceLevel() {
        return experienceLevel;
    }

    public void setExperienceLevel(String experienceLevel) {
        this.experienceLevel = experienceLevel;
    }

    public Double getSalaryMin() {
        return salaryMin;
    }

    public void setSalaryMin(Double salaryMin) {
        this.salaryMin = salaryMin;
    }

    public Double getSalaryMax() {
        return salaryMax;
    }

    public void setSalaryMax(Double salaryMax) {
        this.salaryMax = salaryMax;
    }

    public String getRequiredSkills() {
        return requiredSkills;
    }

    public void setRequiredSkills(String requiredSkills) {
        this.requiredSkills = requiredSkills;
    }

    public LocalDateTime getCreatedAt() {
        return createdAt;
    }

    public LocalDateTime getUpdatedAt() {
        return updatedAt;
    }

    public LocalDateTime getPublishedAt() {
        return publishedAt;
    }

    public LocalDateTime getExpiresAt() {
        return expiresAt;
    }

    public void setExpiresAt(LocalDateTime expiresAt) {
        this.expiresAt = expiresAt;
    }

    public JobStatus getStatus() {
        return status;
    }

    public void setStatus(JobStatus status) {
        if (this.status != JobStatus.PUBLISHED && status == JobStatus.PUBLISHED
                && publishedAt == null) {
            publishedAt = LocalDateTime.now();
        }
        this.status = status;
        this.published = status == JobStatus.PUBLISHED;
    }

    public JobModerationStatus getModerationStatus() {
        return moderationStatus == null ? JobModerationStatus.APPROVED : moderationStatus;
    }

    public void setModerationStatus(JobModerationStatus moderationStatus) {
        this.moderationStatus = moderationStatus;
    }

    public boolean isAvailableAt(LocalDateTime now) {
        return status == JobStatus.PUBLISHED
                && getModerationStatus() == JobModerationStatus.APPROVED
                && (expiresAt == null || expiresAt.isAfter(now));
    }

    public boolean isPublished() {
        return status == JobStatus.PUBLISHED;
    }

    public void setPublished(boolean published) {
        if (!isPublished() && published && publishedAt == null) {
            publishedAt = LocalDateTime.now();
        }
        this.published = published;
        this.status = published ? JobStatus.PUBLISHED : JobStatus.DRAFT;
    }

    public User getCreatedBy() {
        return createdBy;
    }

    public void setCreatedBy(User createdBy) {
        this.createdBy = createdBy;
    }
}
