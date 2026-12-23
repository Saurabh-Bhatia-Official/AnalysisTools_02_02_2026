package com.careerportal.app.controller;

import com.careerportal.app.dto.NotificationPageResponse;
import com.careerportal.app.dto.NotificationResponse;
import com.careerportal.app.dto.UnreadCountResponse;
import com.careerportal.app.service.NotificationService;
import com.careerportal.app.dto.DeviceRegistrationRequest;
import com.careerportal.app.dto.DeviceRegistrationResponse;
import com.careerportal.app.service.AuthEmailService;
import com.careerportal.app.service.DeviceRegistrationService;
import com.careerportal.app.service.FirebasePushService;
import jakarta.validation.Valid;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/notifications")
public class NotificationController {
    private final NotificationService service;
    private final DeviceRegistrationService devices;
    private final AuthEmailService emailService;
    private final FirebasePushService pushService;

    @Autowired
    public NotificationController(NotificationService service,
            DeviceRegistrationService devices,
            AuthEmailService emailService,
            FirebasePushService pushService) {
        this.service = service;
        this.devices = devices;
        this.emailService = emailService;
        this.pushService = pushService;
    }

    public NotificationController(NotificationService service, DeviceRegistrationService devices) {
        this(service, devices, null, null);
    }

    @GetMapping("/dispatch-status")
    public DispatchStatusResponse dispatchStatus() {
        boolean emailConfigured = emailService != null && emailService.isConfigured();
        boolean pushConfigured = pushService != null && pushService.isConfigured();
        return new DispatchStatusResponse(emailConfigured, pushConfigured);
    }

    public record DispatchStatusResponse(boolean emailConfigured, boolean pushConfigured) { }

    @GetMapping("/devices")
    public java.util.List<DeviceRegistrationResponse> devices(Authentication auth) {
        return devices.list(auth.getName());
    }

    @PostMapping("/devices")
    public ResponseEntity<DeviceRegistrationResponse> registerDevice(
            @Valid @RequestBody DeviceRegistrationRequest request, Authentication auth) {
        return ResponseEntity.ok(devices.register(auth.getName(), request));
    }

    @DeleteMapping("/devices/{id}")
    public ResponseEntity<Void> unregisterDevice(@PathVariable Long id, Authentication auth) {
        devices.unregister(auth.getName(), id);
        return ResponseEntity.noContent().build();
    }

    @PostMapping("/devices/unregister")
    public ResponseEntity<Void> unregisterDeviceByToken(
            @Valid @RequestBody DeviceTokenUnregisterRequest request, Authentication auth) {
        devices.unregisterByToken(auth.getName(), request.token());
        return ResponseEntity.noContent().build();
    }

    public record DeviceTokenUnregisterRequest(
            @jakarta.validation.constraints.NotBlank
            @jakarta.validation.constraints.Size(max = 4096) String token) { }

    @GetMapping
    public NotificationPageResponse list(@RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "20") int size, Authentication auth) {
        return service.list(auth.getName(), page, size);
    }

    @GetMapping("/unread-count")
    public UnreadCountResponse unreadCount(Authentication auth) {
        return new UnreadCountResponse(service.unreadCount(auth.getName()));
    }

    @PatchMapping("/{id}/read")
    public NotificationResponse read(@PathVariable Long id, Authentication auth) {
        return service.markRead(id, auth.getName());
    }

    @PatchMapping("/read-all")
    public ResponseEntity<Void> readAll(Authentication auth) {
        service.markAllRead(auth.getName());
        return ResponseEntity.noContent().build();
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<Void> delete(@PathVariable Long id, Authentication auth) {
        service.delete(id, auth.getName());
        return ResponseEntity.noContent().build();
    }

    @DeleteMapping
    public ResponseEntity<Void> clear(Authentication auth) {
        service.clear(auth.getName());
        return ResponseEntity.noContent().build();
    }
}
