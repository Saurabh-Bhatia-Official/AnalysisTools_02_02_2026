package com.careerportal.app.repository;

import com.careerportal.app.model.DeviceRegistration;
import java.util.List;
import java.util.Optional;
import org.springframework.data.jpa.repository.JpaRepository;

public interface DeviceRegistrationRepository extends JpaRepository<DeviceRegistration, Long> {
    Optional<DeviceRegistration> findByToken(String token);
    Optional<DeviceRegistration> findByIdAndUserId(Long id, Long userId);
    List<DeviceRegistration> findByUserIdAndActiveTrue(Long userId);
    boolean existsByUserIdAndActiveTrue(Long userId);
}
