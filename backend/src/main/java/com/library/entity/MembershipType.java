package com.library.entity;

import jakarta.persistence.*;
import java.math.BigDecimal;

/** Table membership_types: lending policy (limits, loan period, fine rate). */
@Entity
@Table(name = "membership_types")
public class MembershipType {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "membership_type_id")
    private Integer membershipTypeId;

    private String name;

    @Column(name = "max_active_loans")
    private Short maxActiveLoans;

    @Column(name = "loan_period_days")
    private Short loanPeriodDays;

    @Column(name = "daily_fine")
    private BigDecimal dailyFine;

    @Column(name = "max_unpaid_fines")
    private BigDecimal maxUnpaidFines;

    public Integer getMembershipTypeId() { return membershipTypeId; }
    public String getName() { return name; }
    public Short getMaxActiveLoans() { return maxActiveLoans; }
    public Short getLoanPeriodDays() { return loanPeriodDays; }
    public BigDecimal getDailyFine() { return dailyFine; }
    public BigDecimal getMaxUnpaidFines() { return maxUnpaidFines; }
}
