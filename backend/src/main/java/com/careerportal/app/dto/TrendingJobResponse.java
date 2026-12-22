package com.careerportal.app.dto;

public record TrendingJobResponse(JobResponse job, long applicationCount, int periodDays) { }
