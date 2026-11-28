package com.library.service;

import com.library.entity.ActiveLoanView;
import com.library.entity.Loan;
import com.library.entity.Member;
import com.library.repository.ActiveLoanViewRepository;
import com.library.repository.CirculationRepository;
import com.library.repository.CopyStatusViewRepository;
import com.library.repository.LoanRepository;
import com.library.repository.MemberRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;

/**
 * Lending, returning and renewing. Each public method is ONE database
 * transaction: if the stored function raises an error, everything done in
 * the method is rolled back and the error message reaches the UI.
 */
@Service
public class LoanService {

    private final ActiveLoanViewRepository activeLoans;
    private final LoanRepository loans;
    private final CopyStatusViewRepository copies;
    private final MemberRepository members;
    private final CirculationRepository circulation;

    public LoanService(ActiveLoanViewRepository activeLoans, LoanRepository loans, CopyStatusViewRepository copies,
                       MemberRepository members, CirculationRepository circulation) {
        this.activeLoans = activeLoans;
        this.loans = loans;
        this.copies = copies;
        this.members = members;
        this.circulation = circulation;
    }

    public record LoanRow(Integer loanId, Integer bookId, String title, String barcode, Integer memberId,
                          String memberName, String memberEmail, String memberPhone, LocalDate loanedOn,
                          LocalDate dueOn, int daysLeft, int daysOverdue, boolean overdue,
                          BigDecimal estimatedFine, int renewals, boolean mine, boolean canReturn) { }

    public record CheckoutResult(Integer loanId, Integer bookId, String title, LocalDate dueOn, String memberName) { }

    public record ReturnResult(Integer loanId, Integer bookId, String title, LocalDate returnedOn, int daysLate,
                               BigDecimal fine, boolean heldForNextMember) { }

    public record RenewResult(Integer loanId, LocalDate dueOn, int renewals) { }

    public record HistoryRow(Integer loanId, Integer bookId, String title, LocalDate loanedOn, LocalDate dueOn,
                             LocalDate returnedOn, boolean late) { }

    /** filter: "all" (default), "overdue" or "mine". */
    @Transactional(readOnly = true)
    public List<LoanRow> list(String filter, Member viewer) {
        List<ActiveLoanView> rows = switch (filter == null ? "all" : filter) {
            case "overdue" -> activeLoans.findByOverdueTrueOrderByDaysOverdueDescTitleAsc();
            case "mine" -> activeLoans.findByMemberIdOrderByDueOnAsc(viewer.getMemberId());
            default -> activeLoans.findAllByOrderByDueOnAscTitleAsc();
        };
        return rows.stream().map(l -> toRow(l, viewer)).toList();
    }

    /**
     * Lend a book. Members borrow for themselves; a librarian may lend to any member.
     * fn_checkout picks the copy and its trigger checks limits, fines, holds, card status.
     */
    @Transactional
    public CheckoutResult checkout(int bookId, Integer forMemberId, Member viewer) {
        int target = viewer.getMemberId();
        if (forMemberId != null && forMemberId != target) {
            if (!viewer.isLibrarian()) {
                throw ApiException.forbidden("Only librarians can lend books to other members.");
            }
            if (!members.existsById(forMemberId)) {
                throw ApiException.notFound("That member does not exist.");
            }
            target = forMemberId;
        }
        Integer loanId = circulation.checkout(target, bookId);
        ActiveLoanView l = activeLoans.findById(loanId).orElseThrow();
        return new CheckoutResult(loanId, l.getBookId(), l.getTitle(), l.getDueOn(),
                AuthService.visibleName(viewer, l.getMemberId(), l.getMemberName()));
    }

    /** Return a book. Members return their own; librarians return anyone's. Fines are made by a trigger. */
    @Transactional
    public ReturnResult returnLoan(int loanId, Member viewer) {
        ActiveLoanView l = activeLoans.findById(loanId)
                .orElseThrow(() -> ApiException.notFound("This loan is not open any more (it may already be returned)."));
        if (!viewer.isLibrarian() && !l.getMemberId().equals(viewer.getMemberId())) {
            throw ApiException.forbidden("Only " + AuthService.shortName(l.getMemberName()) + " can return this book.");
        }
        BigDecimal fine = circulation.returnLoan(loanId);
        boolean held = copies.findById(l.getCopyId()).map(c -> "on_hold".equals(c.getState())).orElse(false);
        return new ReturnResult(loanId, l.getBookId(), l.getTitle(), LocalDate.now(),
                Math.max(0, l.getDaysOverdue()), fine, held);
    }

    @Transactional
    public RenewResult renew(int loanId, Member viewer) {
        ActiveLoanView l = activeLoans.findById(loanId)
                .orElseThrow(() -> ApiException.notFound("This loan is not open any more."));
        if (!viewer.isLibrarian() && !l.getMemberId().equals(viewer.getMemberId())) {
            throw ApiException.forbidden("You can only renew your own books.");
        }
        LocalDate newDue = circulation.renewLoan(loanId);
        return new RenewResult(loanId, newDue, l.getRenewals() + 1);
    }

    @Transactional(readOnly = true)
    public List<HistoryRow> history(Member viewer) {
        List<Loan> rows = loans.findHistory(viewer.getMemberId());
        return rows.stream().map(l -> new HistoryRow(l.getLoanId(), l.getCopy().getBook().getBookId(),
                l.getCopy().getBook().getTitle(), l.getLoanedOn(), l.getDueOn(), l.getReturnedOn(),
                l.getReturnedOn().isAfter(l.getDueOn()))).toList();
    }

    private LoanRow toRow(ActiveLoanView l, Member viewer) {
        boolean mine = l.getMemberId().equals(viewer.getMemberId());
        boolean librarian = viewer.isLibrarian();
        return new LoanRow(l.getLoanId(), l.getBookId(), l.getTitle(), l.getBarcode(), l.getMemberId(),
                AuthService.visibleName(viewer, l.getMemberId(), l.getMemberName()),
                librarian ? l.getMemberEmail() : null,          // contact details only for librarians
                librarian ? l.getMemberPhone() : null,
                l.getLoanedOn(), l.getDueOn(), l.getDaysLeft(), l.getDaysOverdue(), l.getOverdue(),
                l.getEstimatedFine(), l.getRenewals(), mine, mine || librarian);
    }
}
