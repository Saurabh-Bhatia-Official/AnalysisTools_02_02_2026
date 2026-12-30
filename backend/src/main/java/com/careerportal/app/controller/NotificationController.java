package com.careerportal.app.controller;

import com.careerportal.app.dto.NotificationPageResponse;
import com.careerportal.app.dto.NotificationResponse;
import com.careerportal.app.dto.UnreadCountResponse;
import com.careerportal.app.service.NotificationService;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/notifications")
public class NotificationController {
    private final NotificationService service;
    public NotificationController(NotificationService service) {
        this.service = service;
    }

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
