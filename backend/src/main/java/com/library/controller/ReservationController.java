package com.library.controller;

import com.library.service.AuthService;
import com.library.service.ReservationService;
import jakarta.servlet.http.HttpSession;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotNull;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import java.util.List;

/** Holds: "keep the next copy for me". */
@RestController
@RequestMapping("/api/reservations")
public class ReservationController {

    private final ReservationService reservations;
    private final AuthService auth;

    public ReservationController(ReservationService reservations, AuthService auth) {
        this.reservations = reservations;
        this.auth = auth;
    }

    public record HoldRequest(@NotNull(message = "Choose a book.") Integer bookId) { }

    @GetMapping("/mine")
    public List<ReservationService.HoldRow> mine(HttpSession session) {
        return reservations.mine(auth.currentMember(session));
    }

    @PostMapping
    public ResponseEntity<ReservationService.HoldRow> place(@Valid @RequestBody HoldRequest body, HttpSession session) {
        var row = reservations.place(body.bookId(), auth.currentMember(session));
        return ResponseEntity.status(HttpStatus.CREATED).body(row);
    }

    @PostMapping("/{reservationId}/cancel")
    public ReservationService.HoldRow cancel(@PathVariable int reservationId, HttpSession session) {
        return reservations.cancel(reservationId, auth.currentMember(session));
    }
}
