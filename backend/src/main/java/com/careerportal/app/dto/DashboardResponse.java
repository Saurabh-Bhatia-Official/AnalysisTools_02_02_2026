
package com.careerportal.app.dto;

public class DashboardResponse {

    private long totalUsers;
    private long totalCandidates;
    private long totalJobs;
    private long publishedJobs;
    private long totalApplications;
    private long totalResumes;
    private long appliedJobs;
    private long savedJobs;
    private Double latestAtsScore;
    private Double averageMatchScore;

    private long pendingApplications;
    private long shortlistedApplications;
    private long acceptedApplications;
    private long rejectedApplications;
    private long withdrawnApplications;
    private long activeUsers;
    private long suspendedUsers;
    private long totalAdmins;
    private long totalRecruiters;
    private long totalCompanies;
    private long activeJobs;
    private long draftJobs;
    private long pausedJobs;
    private long closedJobs;
    private long approvedJobs;
    private long rejectedJobs;
    private long deactivatedJobs;
    private long suspendedJobs;
    private long totalAnalyses;
    private long aiAssistedApplications;
    private long directApplications;
    private double aiAnalysisAdoptionRate;
    private java.time.LocalDate filterFrom;
    private java.time.LocalDate filterTo;
    private java.util.List<DashboardActivityResponse> recentActivity = java.util.List.of();

    public DashboardResponse() {
    }

    public long getTotalUsers() {
        return totalUsers;
    }

    public void setTotalUsers(long totalUsers) {
        this.totalUsers = totalUsers;
    }

    public long getTotalCandidates() {
        return totalCandidates;
    }

    public void setTotalCandidates(long totalCandidates) {
        this.totalCandidates = totalCandidates;
    }

    public long getTotalJobs() {
        return totalJobs;
    }

    public void setTotalJobs(long totalJobs) {
        this.totalJobs = totalJobs;
    }

    public long getPublishedJobs() {
        return publishedJobs;
    }

    public void setPublishedJobs(long publishedJobs) {
        this.publishedJobs = publishedJobs;
    }

    public long getTotalApplications() {
        return totalApplications;
    }

    public void setTotalApplications(long totalApplications) {
        this.totalApplications = totalApplications;
    }

    public long getTotalResumes() {
        return totalResumes;
    }

    public void setTotalResumes(long totalResumes) {
        this.totalResumes = totalResumes;
    }

    public long getAppliedJobs() {
        return appliedJobs;
    }

    public void setAppliedJobs(long appliedJobs) {
        this.appliedJobs = appliedJobs;
    }

    public long getSavedJobs() {
        return savedJobs;
    }

    public void setSavedJobs(long savedJobs) {
        this.savedJobs = savedJobs;
    }

    public Double getLatestAtsScore() {
        return latestAtsScore;
    }

    public void setLatestAtsScore(Double latestAtsScore) {
        this.latestAtsScore = latestAtsScore;
    }

    public Double getAverageMatchScore() {
        return averageMatchScore;
    }

    public void setAverageMatchScore(Double averageMatchScore) {
        this.averageMatchScore = averageMatchScore;
    }

    public long getPendingApplications() {
        return pendingApplications;
    }

    public void setPendingApplications(long pendingApplications) {
        this.pendingApplications = pendingApplications;
    }

    public long getShortlistedApplications() {
        return shortlistedApplications;
    }

    public void setShortlistedApplications(long shortlistedApplications) {
        this.shortlistedApplications = shortlistedApplications;
    }

    public long getAcceptedApplications() {
        return acceptedApplications;
    }

    public void setAcceptedApplications(long acceptedApplications) {
        this.acceptedApplications = acceptedApplications;
    }

    public long getRejectedApplications() {
        return rejectedApplications;
    }

    public void setRejectedApplications(long rejectedApplications) {
        this.rejectedApplications = rejectedApplications;
    }

    public long getWithdrawnApplications() { return withdrawnApplications; }
    public void setWithdrawnApplications(long value) { withdrawnApplications = value; }
    public long getActiveUsers() { return activeUsers; }
    public void setActiveUsers(long value) { activeUsers = value; }
    public long getSuspendedUsers() { return suspendedUsers; }
    public void setSuspendedUsers(long value) { suspendedUsers = value; }
    public long getTotalAdmins() { return totalAdmins; }
    public void setTotalAdmins(long value) { totalAdmins = value; }
    public long getTotalRecruiters() { return totalRecruiters; }
    public void setTotalRecruiters(long value) { totalRecruiters = value; }
    public long getTotalCompanies() { return totalCompanies; }
    public void setTotalCompanies(long value) { totalCompanies = value; }
    public long getActiveJobs() { return activeJobs; }
    public void setActiveJobs(long value) { activeJobs = value; }
    public long getDraftJobs() { return draftJobs; }
    public void setDraftJobs(long value) { draftJobs = value; }
    public long getPausedJobs() { return pausedJobs; }
    public void setPausedJobs(long value) { pausedJobs = value; }
    public long getClosedJobs() { return closedJobs; }
    public void setClosedJobs(long value) { closedJobs = value; }
    public long getApprovedJobs() { return approvedJobs; }
    public void setApprovedJobs(long value) { approvedJobs = value; }
    public long getRejectedJobs() { return rejectedJobs; }
    public void setRejectedJobs(long value) { rejectedJobs = value; }
    public long getDeactivatedJobs() { return deactivatedJobs; }
    public void setDeactivatedJobs(long value) { deactivatedJobs = value; }
    public long getSuspendedJobs() { return suspendedJobs; }
    public void setSuspendedJobs(long value) { suspendedJobs = value; }
    public long getTotalAnalyses() { return totalAnalyses; }
    public void setTotalAnalyses(long value) { totalAnalyses = value; }
    public long getAiAssistedApplications() { return aiAssistedApplications; }
    public void setAiAssistedApplications(long value) { aiAssistedApplications = value; }
    public long getDirectApplications() { return directApplications; }
    public void setDirectApplications(long value) { directApplications = value; }
    public double getAiAnalysisAdoptionRate() { return aiAnalysisAdoptionRate; }
    public void setAiAnalysisAdoptionRate(double value) { aiAnalysisAdoptionRate = value; }
    public java.time.LocalDate getFilterFrom() { return filterFrom; }
    public void setFilterFrom(java.time.LocalDate value) { filterFrom = value; }
    public java.time.LocalDate getFilterTo() { return filterTo; }
    public void setFilterTo(java.time.LocalDate value) { filterTo = value; }
    public java.util.List<DashboardActivityResponse> getRecentActivity() { return recentActivity; }
    public void setRecentActivity(java.util.List<DashboardActivityResponse> value) {
        recentActivity = value == null ? java.util.List.of() : java.util.List.copyOf(value);
    }
}
