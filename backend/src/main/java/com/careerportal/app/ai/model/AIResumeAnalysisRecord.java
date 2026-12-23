package com.careerportal.app.ai.model;

import com.careerportal.app.model.User;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Index;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.PrePersist;
import jakarta.persistence.Table;

import java.time.LocalDateTime;

@Entity
@Table(
        name = "ai_resume_analyses",
        indexes = @Index(
                name = "idx_ai_analysis_user_time",
                columnList = "user_id, analyzed_at"))
public class AIResumeAnalysisRecord {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "user_id", nullable = false)
    private User user;

    @Column(nullable = false)
    private Long resumeId;

    @Column(name = "job_id")
    private Long jobId;

    @Column(nullable = false, length = 255)
    private String resumeFileName;

    @Column(nullable = false, length = 30)
    private String provider;

    @Column(nullable = false, length = 200)
    private String model;

    @Column(nullable = false, columnDefinition = "TEXT")
    private String result;

    @Column(nullable = false, updatable = false)
    private LocalDateTime analyzedAt;

    public AIResumeAnalysisRecord() {
    }

    @PrePersist
    public void onCreate() {
        analyzedAt = LocalDateTime.now();
    }

    public Long getId() {
        return id;
    }

    public User getUser() {
        return user;
    }

    public void setUser(User user) {
        this.user = user;
    }

    public Long getResumeId() {
        return resumeId;
    }

    public void setResumeId(Long resumeId) {
        this.resumeId = resumeId;
    }
    public Long getJobId() { return jobId; }
    public void setJobId(Long jobId) { this.jobId = jobId; }

    public String getResumeFileName() {
        return resumeFileName;
    }

    public void setResumeFileName(String resumeFileName) {
        this.resumeFileName = resumeFileName;
    }

    public String getProvider() {
        return provider;
    }

    public void setProvider(String provider) {
        this.provider = provider;
    }

    public String getModel() {
        return model;
    }

    public void setModel(String model) {
        this.model = model;
    }

    public String getResult() {
        return result;
    }

    public void setResult(String result) {
        this.result = result;
    }

    public LocalDateTime getAnalyzedAt() {
        return analyzedAt;
    }
}
