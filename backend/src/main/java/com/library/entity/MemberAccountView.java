package com.library.entity;

import jakarta.persistence.*;
import org.hibernate.annotations.Immutable;
import java.math.BigDecimal;
import java.time.LocalDate;

/** Read-only mapping of the view v_member_account (totals + "may this member borrow?"). */
@Entity
@Immutable
@Table(name = "v_member_account")
public class MemberAccountView {

    @Id
    @Column(name = "member_id")
    private Integer memberId;

    @Column(name = "full_name")
    private String fullName;

    private String email;
    private String phone;
    private String role;
    private String status;

    @Column(name = "joined_on")
    private LocalDate joinedOn;

    @Column(name = "membership_expires_on")
    private LocalDate membershipExpiresOn;

    @Column(name = "membership_type_id")
    private Integer membershipTypeId;

    @Column(name = "membership_type")
    private String membershipType;

    @Column(name = "max_active_loans")
    private Short maxActiveLoans;

    @Column(name = "loan_period_days")
    private Short loanPeriodDays;

    @Column(name = "daily_fine")
    private BigDecimal dailyFine;

    @Column(name = "active_loans")
    private Integer activeLoans;

    @Column(name = "overdue_loans")
    private Integer overdueLoans;

    @Column(name = "unpaid_fines")
    private BigDecimal unpaidFines;

    @Column(name = "active_holds")
    private Integer activeHolds;

    @Column(name = "block_reason")
    private String blockReason;

    @Column(name = "can_borrow")
    private Boolean canBorrow;

    public Integer getMemberId() { return memberId; }
    public String getFullName() { return fullName; }
    public String getEmail() { return email; }
    public String getPhone() { return phone; }
    public String getRole() { return role; }
    public String getStatus() { return status; }
    public LocalDate getJoinedOn() { return joinedOn; }
    public LocalDate getMembershipExpiresOn() { return membershipExpiresOn; }
    public Integer getMembershipTypeId() { return membershipTypeId; }
    public String getMembershipType() { return membershipType; }
    public Short getMaxActiveLoans() { return maxActiveLoans; }
    public Short getLoanPeriodDays() { return loanPeriodDays; }
    public BigDecimal getDailyFine() { return dailyFine; }
    public Integer getActiveLoans() { return activeLoans; }
    public Integer getOverdueLoans() { return overdueLoans; }
    public BigDecimal getUnpaidFines() { return unpaidFines; }
    public Integer getActiveHolds() { return activeHolds; }
    public String getBlockReason() { return blockReason; }
    public Boolean getCanBorrow() { return canBorrow; }
}
