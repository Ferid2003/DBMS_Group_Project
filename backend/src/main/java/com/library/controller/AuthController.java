package com.library.controller;

import com.library.entity.Member;
import com.library.entity.MemberAccountView;
import com.library.service.AuthService;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpSession;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import java.util.List;

/** Register, sign in, sign out, "who am I". */
@RestController
@RequestMapping("/api")
public class AuthController {

    private final AuthService auth;

    public AuthController(AuthService auth) {
        this.auth = auth;
    }

    @GetMapping("/membership-types")
    public List<AuthService.MembershipTypeDto> membershipTypes() {
        return auth.membershipTypes();
    }

    @PostMapping("/auth/register")
    public ResponseEntity<MemberAccountView> register(@Valid @RequestBody AuthService.RegisterRequest body,
                                                      HttpServletRequest request) {
        Member m = auth.register(body);
        startSession(request, m);
        return ResponseEntity.status(HttpStatus.CREATED).body(auth.account(m.getMemberId()));
    }

    @PostMapping("/auth/login")
    public MemberAccountView login(@Valid @RequestBody AuthService.LoginRequest body, HttpServletRequest request) {
        Member m = auth.authenticate(body);
        startSession(request, m);
        return auth.account(m.getMemberId());
    }

    @PostMapping("/auth/logout")
    public ResponseEntity<Void> logout(HttpServletRequest request) {
        HttpSession s = request.getSession(false);
        if (s != null) s.invalidate();
        return ResponseEntity.noContent().build();
    }

    @GetMapping("/auth/me")
    public MemberAccountView me(HttpSession session) {
        return auth.account(auth.currentMember(session).getMemberId());
    }

    /** A fresh session id on every sign-in (prevents session fixation). */
    private static void startSession(HttpServletRequest request, Member m) {
        HttpSession old = request.getSession(false);
        if (old != null) old.invalidate();
        request.getSession(true).setAttribute(AuthService.SESSION_KEY, m.getMemberId());
    }
}
