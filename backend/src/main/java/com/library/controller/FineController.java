package com.library.controller;

import com.library.service.AuthService;
import com.library.service.FineService;
import jakarta.servlet.http.HttpSession;
import org.springframework.web.bind.annotation.*;
import java.util.List;

@RestController
@RequestMapping("/api/fines")
public class FineController {

    private final FineService fines;
    private final AuthService auth;

    public FineController(FineService fines, AuthService auth) {
        this.fines = fines;
        this.auth = auth;
    }

    @GetMapping("/mine")
    public List<FineService.FineRow> mine(HttpSession session) {
        return fines.mine(auth.currentMember(session));
    }

    /** Librarian desk: every unpaid fine. */
    @GetMapping("/unpaid")
    public List<FineService.FineRow> unpaid(HttpSession session) {
        auth.requireLibrarian(session);
        return fines.unpaid();
    }

    @PostMapping("/{fineId}/pay")
    public FineService.FineRow pay(@PathVariable int fineId, HttpSession session) {
        return fines.pay(fineId, auth.currentMember(session));
    }
}
