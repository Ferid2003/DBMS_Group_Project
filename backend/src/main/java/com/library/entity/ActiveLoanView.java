package com.library.entity;

import jakarta.persistence.*;
import org.hibernate.annotations.Immutable;
import java.math.BigDecimal;
import java.time.LocalDate;

/** Read-only mapping of the view v_active_loans (books that are out, with overdue maths). */
@Entity
@Immutable
@Table(name = "v_active_loans")
public class ActiveLoanView {

    @Id
    @Column(name = "loan_id")
    private Integer loanId;

    @Column(name = "copy_id")
    private Integer copyId;

    private String barcode;

    @Column(name = "book_id")
    private Integer bookId;

    private String title;

    @Column(name = "member_id")
    private Integer memberId;

    @Column(name = "member_name")
    private String memberName;

    @Column(name = "member_email")
    private String memberEmail;

    @Column(name = "member_phone")
    private String memberPhone;

    @Column(name = "loaned_on")
    private LocalDate loanedOn;

    @Column(name = "due_on")
    private LocalDate dueOn;

    private Short renewals;

    @Column(name = "days_left")
    private Integer daysLeft;

    @Column(name = "days_overdue")
    private Integer daysOverdue;

    @Column(name = "is_overdue")
    private Boolean overdue;

    @Column(name = "estimated_fine")
    private BigDecimal estimatedFine;

    public Integer getLoanId() { return loanId; }
    public Integer getCopyId() { return copyId; }
    public String getBarcode() { return barcode; }
    public Integer getBookId() { return bookId; }
    public String getTitle() { return title; }
    public Integer getMemberId() { return memberId; }
    public String getMemberName() { return memberName; }
    public String getMemberEmail() { return memberEmail; }
    public String getMemberPhone() { return memberPhone; }
    public LocalDate getLoanedOn() { return loanedOn; }
    public LocalDate getDueOn() { return dueOn; }
    public Short getRenewals() { return renewals; }
    public Integer getDaysLeft() { return daysLeft; }
    public Integer getDaysOverdue() { return daysOverdue; }
    public Boolean getOverdue() { return overdue; }
    public BigDecimal getEstimatedFine() { return estimatedFine; }
}
