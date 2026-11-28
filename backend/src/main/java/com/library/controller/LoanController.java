package com.library.controller;

import com.library.service.AuthService;
import com.library.service.LoanService;
import jakarta.servlet.http.HttpSession;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotNull;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import java.util.List;

/** The loan ledger: lend (check out), return, renew, history. */
@RestController
@RequestMapping("/api/loans")
public class LoanController {

    private final LoanService loans;
    private final AuthService auth;

    public LoanController(LoanService loans, AuthService auth) {
        this.loans = loans;
        this.auth = auth;
    }

    /** memberId is only used when a librarian lends to someone else. */
    public record CheckoutRequest(@NotNull(message = "Choose a book.") Integer bookId, Integer memberId) { }

    @GetMapping
    public List<LoanService.LoanRow> list(@RequestParam(defaultValue = "all") String filter, HttpSession session) {
        return loans.list(filter, auth.currentMember(session));
    }

    @GetMapping("/history")
    public List<LoanService.HistoryRow> history(HttpSession session) {
        return loans.history(auth.currentMember(session));
    }

    @PostMapping
    public ResponseEntity<LoanService.CheckoutResult> checkout(@Valid @RequestBody CheckoutRequest body,
                                                               HttpSession session) {
        var result = loans.checkout(body.bookId(), body.memberId(), auth.currentMember(session));
        return ResponseEntity.status(HttpStatus.CREATED).body(result);
    }

    @PostMapping("/{loanId}/return")
    public LoanService.ReturnResult returnLoan(@PathVariable int loanId, HttpSession session) {
        return loans.returnLoan(loanId, auth.currentMember(session));
    }

    @PostMapping("/{loanId}/renew")
    public LoanService.RenewResult renew(@PathVariable int loanId, HttpSession session) {
        return loans.renew(loanId, auth.currentMember(session));
    }
}
