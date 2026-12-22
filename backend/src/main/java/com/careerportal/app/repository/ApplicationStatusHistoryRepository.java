package com.careerportal.app.repository;

import com.careerportal.app.model.ApplicationStatusHistory;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface ApplicationStatusHistoryRepository
        extends JpaRepository<ApplicationStatusHistory, Long> {

    List<ApplicationStatusHistory> findByApplication_IdOrderByChangedAtAscIdAsc(
            Long applicationId);
}
