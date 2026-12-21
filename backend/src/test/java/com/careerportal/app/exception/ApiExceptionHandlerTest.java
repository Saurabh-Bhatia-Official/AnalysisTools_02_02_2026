package com.careerportal.app.exception;

import com.careerportal.app.dto.ApiErrorResponse;

import org.junit.jupiter.api.Test;
import org.springframework.http.HttpStatus;
import org.springframework.web.server.ResponseStatusException;

import static org.junit.jupiter.api.Assertions.assertEquals;

class ApiExceptionHandlerTest {

    private final ApiExceptionHandler handler = new ApiExceptionHandler();

    @Test
    void preservesSafeClientErrorMessages() {
        var response = handler.handleResponseStatus(
                new ResponseStatusException(
                        HttpStatus.FORBIDDEN,
                        "Candidate ownership is required."));

        assertEquals(403, response.getStatusCode().value());
        assertEquals(
                new ApiErrorResponse(
                        403,
                        "Forbidden",
                        "Candidate ownership is required."),
                response.getBody());
    }

    @Test
    void doesNotExposeInternalServerErrorReasons() {
        var response = handler.handleResponseStatus(
                new ResponseStatusException(
                        HttpStatus.INTERNAL_SERVER_ERROR,
                        "Sensitive provider detail"));

        assertEquals(500, response.getStatusCode().value());
        assertEquals(
                "The server could not complete the request.",
                response.getBody().message());
    }
}
