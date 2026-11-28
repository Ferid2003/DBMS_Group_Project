package com.library.entity;

import jakarta.persistence.*;
import org.hibernate.annotations.Immutable;
import java.time.LocalDate;

/** Read-only mapping of the view v_copy_status (state of every physical copy). */
@Entity
@Immutable
@Table(name = "v_copy_status")
public class CopyStatusView {

    @Id
    @Column(name = "copy_id")
    private Integer copyId;

    @Column(name = "book_id")
    private Integer bookId;

    private String barcode;

    @Column(name = "shelf_code")
    private String shelfCode;

    @Column(name = "condition")
    private String condition;

    @Column(name = "circulation_status")
    private String circulationStatus;

    @Column(name = "open_loan_id")
    private Integer openLoanId;

    @Column(name = "borrower_id")
    private Integer borrowerId;

    @Column(name = "due_on")
    private LocalDate dueOn;

    @Column(name = "held_for_member_id")
    private Integer heldForMemberId;

    @Column(name = "ready_until")
    private LocalDate readyUntil;

    /** available, on_loan, on_hold, repair, lost or withdrawn */
    private String state;

    public Integer getCopyId() { return copyId; }
    public Integer getBookId() { return bookId; }
    public String getBarcode() { return barcode; }
    public String getShelfCode() { return shelfCode; }
    public String getCondition() { return condition; }
    public String getCirculationStatus() { return circulationStatus; }
    public Integer getOpenLoanId() { return openLoanId; }
    public Integer getBorrowerId() { return borrowerId; }
    public LocalDate getDueOn() { return dueOn; }
    public Integer getHeldForMemberId() { return heldForMemberId; }
    public LocalDate getReadyUntil() { return readyUntil; }
    public String getState() { return state; }
}
