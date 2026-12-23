package com.careerportal.app.service;

import com.google.auth.oauth2.GoogleCredentials;
import com.google.firebase.FirebaseApp;
import com.google.firebase.FirebaseOptions;
import com.google.firebase.messaging.FirebaseMessaging;
import com.google.firebase.messaging.FirebaseMessagingException;
import com.google.firebase.messaging.Message;
import com.google.firebase.messaging.MessagingErrorCode;
import java.io.IOException;
import java.util.concurrent.ExecutionException;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.TimeoutException;
import org.springframework.stereotype.Service;

@Service
public class FirebasePushService {
    private static final String APP_NAME = "careerportal-notifications";

    public static class InvalidPushTokenException extends RuntimeException {
        public InvalidPushTokenException(String message) {
            super(message);
        }
    }

    public boolean isConfigured() {
        String credentialsPath = System.getenv("GOOGLE_APPLICATION_CREDENTIALS");
        if (credentialsPath != null && !credentialsPath.isBlank()) {
            return java.nio.file.Files.isRegularFile(java.nio.file.Path.of(credentialsPath));
        }
        return FirebaseApp.getApps().stream().anyMatch(app -> APP_NAME.equals(app.getName()));
    }

    public void send(String token, String title, String body, String relatedType, Long relatedId) {
        try {
            Message message = Message.builder().setToken(token)
                    .setNotification(com.google.firebase.messaging.Notification.builder()
                            .setTitle(title).setBody(body).build())
                    .putData("relatedEntityType", relatedType == null ? "" : relatedType)
                    .putData("relatedEntityId", relatedId == null ? "" : relatedId.toString()).build();
            FirebaseMessaging.getInstance(firebaseApp()).sendAsync(message).get(10, TimeUnit.SECONDS);
        } catch (InterruptedException exception) {
            Thread.currentThread().interrupt();
            throw new IllegalStateException("Push notification delivery was interrupted.");
        } catch (ExecutionException exception) {
            if (exception.getCause() instanceof FirebaseMessagingException fme) {
                MessagingErrorCode code = fme.getMessagingErrorCode();
                if (code == MessagingErrorCode.UNREGISTERED
                        || code == MessagingErrorCode.INVALID_ARGUMENT
                        || code == MessagingErrorCode.SENDER_ID_MISMATCH) {
                    throw new InvalidPushTokenException("Device push token is invalid or unregistered.");
                }
            }
            throw new IllegalStateException("Push notification delivery failed.");
        } catch (TimeoutException exception) {
            throw new IllegalStateException("Push notification delivery timed out.");
        } catch (IOException exception) {
            throw new IllegalStateException("Firebase push credentials are unavailable.");
        }
    }

    private FirebaseApp firebaseApp() throws IOException {
        for (FirebaseApp app : FirebaseApp.getApps()) {
            if (APP_NAME.equals(app.getName())) return app;
        }
        synchronized (FirebasePushService.class) {
            for (FirebaseApp app : FirebaseApp.getApps()) {
                if (APP_NAME.equals(app.getName())) return app;
            }
            FirebaseOptions options = FirebaseOptions.builder()
                    .setCredentials(GoogleCredentials.getApplicationDefault()).build();
            return FirebaseApp.initializeApp(options, APP_NAME);
        }
    }
}
