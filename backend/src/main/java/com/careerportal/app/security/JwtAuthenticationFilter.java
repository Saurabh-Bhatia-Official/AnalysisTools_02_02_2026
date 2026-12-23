
package com.careerportal.app.security;

import java.io.IOException;

import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.security.core.userdetails.UserDetailsService;
import org.springframework.security.web.authentication.WebAuthenticationDetailsSource;
import org.springframework.stereotype.Component;
import org.springframework.web.filter.OncePerRequestFilter;
import org.springframework.beans.factory.ObjectProvider;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import com.careerportal.app.repository.UserRepository;
import com.careerportal.app.service.LoginSessionService;

@Component
public class JwtAuthenticationFilter extends OncePerRequestFilter {

    private static final Logger logger =
            LoggerFactory.getLogger(JwtAuthenticationFilter.class);

    private final JwtService jwtService;
    private final UserDetailsService userDetailsService;
    private final UserRepository userRepository;
    private final ObjectProvider<LoginSessionService> loginSessionServices;

    public JwtAuthenticationFilter(
            JwtService jwtService,
            UserDetailsService userDetailsService,
            UserRepository userRepository,
            ObjectProvider<LoginSessionService> loginSessionServices) {

        this.jwtService = jwtService;
        this.userDetailsService = userDetailsService;
        this.userRepository = userRepository;
        this.loginSessionServices = loginSessionServices;
    }

    @Override
    protected void doFilterInternal(
            HttpServletRequest request,
            HttpServletResponse response,
            FilterChain filterChain)
            throws ServletException, IOException {

        final String authHeader = request.getHeader("Authorization");

        if (authHeader == null || !authHeader.startsWith("Bearer ")) {
            filterChain.doFilter(request, response);
            return;
        }

        String token = authHeader.substring(7);

        try {
            String email = jwtService.extractUsername(token);

            if (email != null
                    && SecurityContextHolder.getContext().getAuthentication() == null) {

                UserDetails userDetails = userDetailsService.loadUserByUsername(email);
                int tokenVersion = userRepository.findByEmail(email)
                        .map(user -> user.getTokenVersion())
                        .orElse(-1);

                String sessionId = jwtService.extractSessionId(token);
                boolean sessionValid = true;
                if (sessionId != null) {
                    LoginSessionService sessions = loginSessionServices.getIfAvailable();
                    sessionValid = sessions != null && sessions.isActive(sessionId,
                            userRepository.findByEmail(email).map(user -> user.getId()).orElse(-1L));
                }
                if (userDetails.isEnabled() && sessionValid
                        && jwtService.isTokenValid(token, userDetails, tokenVersion)) {

                    UsernamePasswordAuthenticationToken authentication = new UsernamePasswordAuthenticationToken(
                            userDetails,
                            null,
                            userDetails.getAuthorities());

                    authentication.setDetails(
                            new WebAuthenticationDetailsSource()
                                    .buildDetails(request));

                    SecurityContextHolder.getContext()
                            .setAuthentication(authentication);
                } else {
                    logger.warn(
                            "JWT validation rejected {} {}: token expired or subject does not match",
                            request.getMethod(),
                            request.getRequestURI());
                }
            }

        } catch (RuntimeException exception) {
            SecurityContextHolder.clearContext();
            logger.warn(
                    "JWT authentication failed for {} {} ({})",
                    request.getMethod(),
                    request.getRequestURI(),
                    exception.getClass().getSimpleName());
        }

        filterChain.doFilter(request, response);
    }
}
