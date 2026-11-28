package com.library.entity;

import jakarta.persistence.*;
import java.math.BigDecimal;
import java.time.LocalDate;

/** Table fines. Overdue fines are created by the trg_loans_after_return trigger. */
@Entity
@Table(name = "fines")
public class Fine {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "fine_id")
    private Integer fineId;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "loan_id")
    private Loan loan;

    private String reason;

    @Column(name = "days_late")
    private Integer daysLate;

    private BigDecimal amount;

    @Column(name = "issued_on")
    private LocalDate issuedOn;

    @Column(name = "paid_on")
    private LocalDate paidOn;

    public boolean isPaid() { return paidOn != null; }

    public void markPaid(LocalDate day) { this.paidOn = day; }

    public Integer getFineId() { return fineId; }
    public Loan getLoan() { return loan; }
    public String getReason() { return reason; }
    public Integer getDaysLate() { return daysLate; }
    public BigDecimal getAmount() { return amount; }
    public LocalDate getIssuedOn() { return issuedOn; }
    public LocalDate getPaidOn() { return paidOn; }
}
