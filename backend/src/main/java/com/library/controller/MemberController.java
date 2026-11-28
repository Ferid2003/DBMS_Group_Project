package com.library.controller;

import com.library.entity.MemberAccountView;
import com.library.service.AuthService;
import com.library.service.MemberService;
import jakarta.servlet.http.HttpSession;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import org.springframework.web.bind.annotation.*;
import java.util.List;

/** Librarian only: see every card and suspend / reinstate members. */
@RestController
@RequestMapping("/api/members")
public class MemberController {

    private final MemberService members;
    private final AuthService auth;

    public MemberController(MemberService members, AuthService auth) {
        this.members = members;
        this.auth = auth;
    }

    public record StatusRequest(@NotBlank String status) { }

    @GetMapping
    public List<MemberAccountView> list(HttpSession session) {
        auth.requireLibrarian(session);
        return members.list();
    }

    @PostMapping("/{memberId}/status")
    public MemberAccountView setStatus(@PathVariable int memberId, @Valid @RequestBody StatusRequest body,
                                       HttpSession session) {
        return members.setStatus(memberId, body.status(), auth.requireLibrarian(session));
    }
}
