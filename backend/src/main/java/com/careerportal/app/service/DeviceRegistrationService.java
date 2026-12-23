package com.careerportal.app.service;

import com.careerportal.app.dto.DeviceRegistrationRequest;
import com.careerportal.app.dto.DeviceRegistrationResponse;
import com.careerportal.app.model.DeviceRegistration;
import com.careerportal.app.model.User;
import com.careerportal.app.repository.DeviceRegistrationRepository;
import com.careerportal.app.repository.UserRepository;
import java.time.LocalDateTime;
import java.util.List;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

@Service
public class DeviceRegistrationService {
    private final DeviceRegistrationRepository devices;
    private final UserRepository users;
    public DeviceRegistrationService(DeviceRegistrationRepository devices, UserRepository users) {
        this.devices = devices; this.users = users;
    }
    @Transactional
    public DeviceRegistrationResponse register(String email, DeviceRegistrationRequest request) {
        User user = user(email);
        DeviceRegistration device = devices.findByToken(request.token()).orElseGet(DeviceRegistration::new);
        device.setUser(user);
        device.setToken(request.token().trim());
        device.setPlatform(request.platform());
        device.touch(LocalDateTime.now());
        return DeviceRegistrationResponse.from(devices.save(device));
    }
    @Transactional(readOnly = true)
    public List<DeviceRegistrationResponse> list(String email) {
        return devices.findByUserIdAndActiveTrue(user(email).getId()).stream()
                .map(DeviceRegistrationResponse::from).toList();
    }
    @Transactional
    public void unregister(String email, Long id) {
        User user = user(email);
        DeviceRegistration device = devices.findByIdAndUserId(id, user.getId())
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Device registration not found."));
        device.setActive(false);
        devices.save(device);
    }

    @Transactional
    public void unregisterByToken(String email, String rawToken) {
        if (rawToken == null || rawToken.isBlank()) return;
        User user = user(email);
        devices.findByToken(rawToken.trim())
                .filter(device -> device.getUser().getId().equals(user.getId()))
                .ifPresent(device -> {
                    device.setActive(false);
                    devices.save(device);
                });
    }
    private User user(String email) {
        return users.findByEmail(email).orElseThrow(() ->
                new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Authentication required."));
    }
}
