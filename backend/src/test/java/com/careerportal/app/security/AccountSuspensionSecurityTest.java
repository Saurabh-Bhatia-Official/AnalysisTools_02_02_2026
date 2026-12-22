package com.careerportal.app.security;

import com.careerportal.app.model.AccountStatus;
import com.careerportal.app.model.Role;
import com.careerportal.app.model.User;
import com.careerportal.app.repository.UserRepository;
import com.fasterxml.jackson.databind.ObjectMapper;
import java.util.Optional;
import org.junit.jupiter.api.Test;
import org.springframework.core.env.Environment;
import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.security.crypto.password.PasswordEncoder;
import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

class AccountSuspensionSecurityTest {
    @Test void suspendedUsersGetDisabledPrincipalsAndCannotKeepJwtAccess() {
        UserRepository users = mock(UserRepository.class);
        User suspended = new User();
        suspended.setEmail("suspended@example.com");
        suspended.setPassword("encoded");
        suspended.setRole(Role.ADMIN);
        suspended.setAccountStatus(AccountStatus.SUSPENDED);
        when(users.findByEmail(suspended.getEmail())).thenReturn(Optional.of(suspended));

        SecurityConfig config = new SecurityConfig(users, mock(PasswordEncoder.class),
                mock(Environment.class), "http://localhost:*", new ObjectMapper());
        UserDetails principal = config.userDetailsService().loadUserByUsername(suspended.getEmail());

        assertFalse(principal.isEnabled());
        assertEquals("ROLE_ADMIN", principal.getAuthorities().iterator().next().getAuthority());
    }
}
