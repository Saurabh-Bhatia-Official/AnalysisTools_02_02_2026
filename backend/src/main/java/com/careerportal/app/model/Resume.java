
package com.careerportal.app.model;

import jakarta.persistence.*;
import java.time.LocalDateTime;

@Entity
@Table(name = "resumes")
public class Resume {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    private String originalFileName;

    @Column(nullable = false, unique = true)
    private String storedFileName;

    private String filePath;

    private String contentType;

    private Long fileSize;

    @Column(name = "version_number", nullable = false, columnDefinition = "integer default 1")
    private int versionNumber = 1;

    @Column(name = "is_default", nullable = false, columnDefinition = "boolean default false")
    private boolean defaultResume;

    @Column(name = "supersedes_resume_id")
    private Long supersedesResumeId;

    private LocalDateTime uploadedAt;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "user_id", nullable = false)
    private User user;

    public Resume() {
    }

    @PrePersist
    public void onCreate() {
        uploadedAt = LocalDateTime.now();
    }

    public Long getId() {
        return id;
    }

    public String getOriginalFileName() {
        return originalFileName;
    }

    public void setOriginalFileName(String originalFileName) {
        this.originalFileName = originalFileName;
    }

    public String getStoredFileName() {
        return storedFileName;
    }

    public void setStoredFileName(String storedFileName) {
        this.storedFileName = storedFileName;
    }

    public String getFilePath() {
        return filePath;
    }

    public void setFilePath(String filePath) {
        this.filePath = filePath;
    }

    public String getContentType() {
        return contentType;
    }

    public void setContentType(String contentType) {
        this.contentType = contentType;
    }

    public Long getFileSize() {
        return fileSize;
    }

    public int getVersionNumber() { return versionNumber; }
    public void setVersionNumber(int versionNumber) { this.versionNumber = Math.max(1, versionNumber); }
    public boolean isDefaultResume() { return defaultResume; }
    public void setDefaultResume(boolean defaultResume) { this.defaultResume = defaultResume; }
    public Long getSupersedesResumeId() { return supersedesResumeId; }
    public void setSupersedesResumeId(Long supersedesResumeId) { this.supersedesResumeId = supersedesResumeId; }

    public void setFileSize(Long fileSize) {
        this.fileSize = fileSize;
    }

    public LocalDateTime getUploadedAt() {
        return uploadedAt;
    }

    public User getUser() {
        return user;
    }

    public void setUser(User user) {
        this.user = user;
    }
}
