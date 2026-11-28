package com.library.entity;

import jakarta.persistence.*;
import java.time.LocalDate;

/**
 * Table loans. New loans, returns and renewals are made by the database
 * functions fn_checkout / fn_return_loan / fn_renew_loan (see
 * CirculationRepository), so every business rule is applied in one place.
 */
@Entity
@Table(name = "loans")
public class Loan {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "loan_id")
    private Integer loanId;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "copy_id")
    private Copy copy;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "member_id")
    private Member member;

    @Column(name = "loaned_on")
    private LocalDate loanedOn;

    @Column(name = "due_on")
    private LocalDate dueOn;

    @Column(name = "returned_on")
    private LocalDate returnedOn;

    private Short renewals;

    public Integer getLoanId() { return loanId; }
    public Copy getCopy() { return copy; }
    public Member getMember() { return member; }
    public LocalDate getLoanedOn() { return loanedOn; }
    public LocalDate getDueOn() { return dueOn; }
    public LocalDate getReturnedOn() { return returnedOn; }
    public Short getRenewals() { return renewals; }
}
