package com.careerportal.app.model;

import jakarta.persistence.*;
import java.time.LocalDateTime;

@Entity
@Table(
    name = "resume_version_pins",
    uniqueConstraints = @UniqueConstraint(
        name = "uk_resume_version_pin_user_resume",
        columnNames = {"user_id", "resume_id"}
    ),
    indexes = @Index(name = "idx_resume_pin_user", columnList = "user_id, pinned_at")
)
public class ResumeVersionPin {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "user_id", nullable = false)
    private User user;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "resume_id", nullable = false)
    private Resume resume;

    @Column(name = "version_number", nullable = false)
    private int versionNumber;

    @Column(nullable = false, length = 120)
    private String label;

    @Column(name = "file_name_snapshot", nullable = false, length = 255)
    private String fileNameSnapshot;

    @Column(name = "pinned_at", nullable = false)
    private LocalDateTime pinnedAt;

    @PrePersist
    void onCreate() {
        if (pinnedAt == null) pinnedAt = LocalDateTime.now();
    }

    public Long getId() { return id; }
    public User getUser() { return user; }
    public void setUser(User user) { this.user = user; }
    public Resume getResume() { return resume; }
    public void setResume(Resume resume) { this.resume = resume; }
    public int getVersionNumber() { return versionNumber; }
    public void setVersionNumber(int versionNumber) { this.versionNumber = versionNumber; }
    public String getLabel() { return label; }
    public void setLabel(String label) { this.label = label; }
    public String getFileNameSnapshot() { return fileNameSnapshot; }
    public void setFileNameSnapshot(String fileNameSnapshot) { this.fileNameSnapshot = fileNameSnapshot; }
    public LocalDateTime getPinnedAt() { return pinnedAt; }
}
