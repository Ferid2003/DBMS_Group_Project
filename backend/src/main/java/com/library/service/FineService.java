package com.library.service;

import com.library.entity.Fine;
import com.library.entity.Member;
import com.library.repository.FineRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.util.List;

/** Fines: list and pay. Overdue fines are created automatically by the return trigger. */
@Service
public class FineService {

    private final FineRepository fines;

    public FineService(FineRepository fines) {
        this.fines = fines;
    }

    public record FineRow(Integer fineId, Integer loanId, String title, Integer memberId, String memberName,
                          String memberEmail, String reason, Integer daysLate, BigDecimal amount,
                          LocalDate issuedOn, LocalDate paidOn) { }

    @Transactional(readOnly = true)
    public List<FineRow> mine(Member viewer) {
        return fines.findByMember(viewer.getMemberId()).stream().map(this::toRow).toList();
    }

    @Transactional(readOnly = true)
    public List<FineRow> unpaid() {
        return fines.findUnpaid().stream().map(this::toRow).toList();
    }

    /** Members pay their own fines (simulated payment); librarians record payment for anyone. */
    @Transactional
    public FineRow pay(int fineId, Member viewer) {
        Fine f = fines.findWithMember(fineId).orElseThrow(() -> ApiException.notFound("This fine does not exist."));
        if (!viewer.isLibrarian() && !f.getLoan().getMember().getMemberId().equals(viewer.getMemberId())) {
            throw ApiException.forbidden("You can only pay your own fines.");
        }
        if (f.isPaid()) {
            throw ApiException.badRequest("This fine was already paid on "
                    + f.getPaidOn().format(DateTimeFormatter.ofPattern("d MMM yyyy")) + ".");
        }
        f.markPaid(LocalDate.now());
        fines.saveAndFlush(f);
        return toRow(f);
    }

    private FineRow toRow(Fine f) {
        var loan = f.getLoan();
        var member = loan.getMember();
        return new FineRow(f.getFineId(), loan.getLoanId(), loan.getCopy().getBook().getTitle(),
                member.getMemberId(), member.getFullName(), member.getEmail(), f.getReason(), f.getDaysLate(),
                f.getAmount(), f.getIssuedOn(), f.getPaidOn());
    }
}
