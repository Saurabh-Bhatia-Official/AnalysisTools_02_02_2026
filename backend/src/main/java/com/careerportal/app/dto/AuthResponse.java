
package com.careerportal.app.dto;

public class AuthResponse {

    private String message;
    private String token;
    private String refreshToken;
    private UserData user;

    public AuthResponse() {}

    public AuthResponse(
            String message,
            String token,
            Long userId,
            String name,
            String email,
            String role) {

        this.message = message;
        this.token = token;
        this.user = new UserData(userId, name, email, role);
    }

    public AuthResponse(String message, String token, String refreshToken,
            Long userId, String name, String email, String role) {
        this(message, token, userId, name, email, role);
        this.refreshToken = refreshToken;
    }

    public String getMessage() {
        return message;
    }

    public String getToken() {
        return token;
    }

    public String getRefreshToken() { return refreshToken; }

    public UserData getUser() {
        return user;
    }

    public static class UserData {

        private Long id;
        private String fullName;
        private String email;
        private String role;

        public UserData() {}

        public UserData(Long id, String fullName, String email, String role) {
            this.id = id;
            this.fullName = fullName;
            this.email = email;
            this.role = role;
        }

        public Long getId() {
            return id;
        }

        public String getFullName() {
            return fullName;
        }

        public String getEmail() {
            return email;
        }

        public String getRole() {
            return role;
        }
    }
}
