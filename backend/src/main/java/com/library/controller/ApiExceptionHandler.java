package com.library.controller;

import com.library.service.ApiException;
import org.postgresql.util.PSQLException;
import org.postgresql.util.ServerErrorMessage;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.dao.DataAccessException;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.http.converter.HttpMessageNotReadableException;
import org.springframework.web.bind.MethodArgumentNotValidException;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;
import org.springframework.web.method.annotation.MethodArgumentTypeMismatchException;
import org.springframework.web.servlet.resource.NoResourceFoundException;
import java.util.LinkedHashMap;
import java.util.Map;

/**
 * Turns every failure into JSON: {"error": "...", "field": "...", "fields": {...}}.
 *
 * Database failures are the interesting part: when a trigger, CHECK, UNIQUE
 * or FOREIGN KEY rejects a statement, PostgreSQL aborts the statement, Spring
 * rolls the whole @Transactional method back, and here the PostgreSQL
 * SQLSTATE decides the HTTP status while the message is shown to the user.
 */
@RestControllerAdvice
public class ApiExceptionHandler {

    private static final Logger log = LoggerFactory.getLogger(ApiExceptionHandler.class);

    /** Friendlier text for the constraints a user can realistically hit from the UI. */
    private static final Map<String, String> CONSTRAINT_MESSAGES = Map.of(
            "uq_members_email", "This email already has a library card. Try signing in.",
            "ux_loans_one_open_per_copy", "This copy is already out on loan.",
            "ux_reservations_one_active", "You already have a hold on this book.",
            "ck_members_email", "That does not look like an email address. Example: name@mail.com",
            "ck_members_phone", "Use digits only, for example +994 50 123 45 67.",
            "ck_members_name", "Please type your full name.");

    @ExceptionHandler(ApiException.class)
    public ResponseEntity<Map<String, Object>> api(ApiException e) {
        return body(e.getStatus(), e.getMessage(), e.getField(), null);
    }

    @ExceptionHandler(MethodArgumentNotValidException.class)
    public ResponseEntity<Map<String, Object>> invalid(MethodArgumentNotValidException e) {
        Map<String, String> fields = new LinkedHashMap<>();
        e.getBindingResult().getFieldErrors().forEach(fe -> fields.putIfAbsent(fe.getField(), fe.getDefaultMessage()));
        String first = fields.values().stream().findFirst().orElse("Some values are missing.");
        return body(HttpStatus.BAD_REQUEST, first, null, fields);
    }

    @ExceptionHandler({HttpMessageNotReadableException.class, MethodArgumentTypeMismatchException.class})
    public ResponseEntity<Map<String, Object>> unreadable(Exception e) {
        return body(HttpStatus.BAD_REQUEST, "The request could not be read.", null, null);
    }

    @ExceptionHandler(DataAccessException.class)
    public ResponseEntity<Map<String, Object>> database(DataAccessException e) {
        PSQLException pg = findPostgresError(e);
        if (pg == null) {
            log.error("Database error", e);
            return body(HttpStatus.INTERNAL_SERVER_ERROR, "The database could not complete the request.", null, null);
        }
        ServerErrorMessage server = pg.getServerErrorMessage();
        String message = server != null && server.getMessage() != null ? server.getMessage() : pg.getMessage();
        String constraint = server == null ? null : server.getConstraint();
        if (constraint != null && CONSTRAINT_MESSAGES.containsKey(constraint)) {
            message = CONSTRAINT_MESSAGES.get(constraint);
        }
        String state = pg.getSQLState() == null ? "" : pg.getSQLState();
        HttpStatus status = switch (state) {
            case "P0001", "23505" -> HttpStatus.CONFLICT;   // business rule (RAISE EXCEPTION) / duplicate
            case "23514", "23502", "23503", "22P02", "22001" -> HttpStatus.BAD_REQUEST; // CHECK / NOT NULL / FK / bad value
            default -> HttpStatus.INTERNAL_SERVER_ERROR;
        };
        if (status == HttpStatus.INTERNAL_SERVER_ERROR) {
            log.error("Unexpected database error {}", state, e);
            message = "The database could not complete the request.";
        } else {
            log.info("Rejected by the database [{}]: {}", state, message);
        }
        String field = constraint != null && constraint.startsWith("uq_members_email") ? "email" : null;
        Map<String, Object> extra = new LinkedHashMap<>();
        extra.put("sqlState", state);
        return body(status, message, field, null, extra);
    }

    @ExceptionHandler(NoResourceFoundException.class)
    public ResponseEntity<Map<String, Object>> notFound(NoResourceFoundException e) {
        return body(HttpStatus.NOT_FOUND, "Not found.", null, null);
    }

    @ExceptionHandler(Exception.class)
    public ResponseEntity<Map<String, Object>> other(Exception e) {
        log.error("Unexpected error", e);
        return body(HttpStatus.INTERNAL_SERVER_ERROR, "Something went wrong. Please try again.", null, null);
    }

    private static PSQLException findPostgresError(Throwable t) {
        while (t != null) {
            if (t instanceof PSQLException p) return p;
            t = t.getCause();
        }
        return null;
    }

    private static ResponseEntity<Map<String, Object>> body(HttpStatus status, String message, String field,
                                                            Map<String, String> fields) {
        return body(status, message, field, fields, Map.of());
    }

    private static ResponseEntity<Map<String, Object>> body(HttpStatus status, String message, String field,
                                                            Map<String, String> fields, Map<String, Object> extra) {
        Map<String, Object> json = new LinkedHashMap<>();
        json.put("status", status.value());
        json.put("error", message);
        if (field != null) json.put("field", field);
        if (fields != null && !fields.isEmpty()) json.put("fields", fields);
        json.putAll(extra);
        return ResponseEntity.status(status).body(json);
    }
}
