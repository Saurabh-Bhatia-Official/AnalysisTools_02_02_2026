package com.careerportal.app.dto;

import com.careerportal.app.model.DeviceRegistration;
import java.time.LocalDateTime;

public record DeviceRegistrationResponse(Long id, String platform, LocalDateTime lastSeenAt) {
    public static DeviceRegistrationResponse from(DeviceRegistration registration) {
        return new DeviceRegistrationResponse(registration.getId(), registration.getPlatform(),
                registration.getLastSeenAt());
    }
}
