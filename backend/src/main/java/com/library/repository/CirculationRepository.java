package com.library.repository;

import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Repository;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.Map;

/**
 * Calls the PL/pgSQL workflow functions from 04_views_routines.sql.
 * The database checks every lending rule inside those functions and their
 * triggers, so the Java code cannot bypass a rule by mistake.
 * JdbcTemplate shares the JPA connection and transaction (JpaTransactionManager).
 */
@Repository
public class CirculationRepository {

    private final JdbcTemplate jdbc;

    public CirculationRepository(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    /** fn_checkout(member, book): returns the new loan id. */
    public Integer checkout(int memberId, int bookId) {
        return jdbc.queryForObject("SELECT library.fn_checkout(?, ?)", Integer.class, memberId, bookId);
    }

    /** fn_return_loan(loan): returns the overdue fine that was created (0 when on time). */
    public BigDecimal returnLoan(int loanId) {
        return jdbc.queryForObject("SELECT library.fn_return_loan(?)", BigDecimal.class, loanId);
    }

    /** fn_renew_loan(loan): returns the new due date. */
    public LocalDate renewLoan(int loanId) {
        return jdbc.queryForObject("SELECT library.fn_renew_loan(?)", LocalDate.class, loanId);
    }

    /** fn_promote_next_reservation(copy): hands a freed copy to the next member in the queue. */
    public void promoteNextReservation(int copyId) {
        jdbc.queryForObject("SELECT library.fn_promote_next_reservation(?)", Integer.class, copyId);
    }

    /** fn_expire_reservations(): expires holds that were not collected in time. */
    public int expireReservations() {
        Integer n = jdbc.queryForObject("SELECT library.fn_expire_reservations()", Integer.class);
        return n == null ? 0 : n;
    }

    /** Numbers for the home page, read from the views. */
    public Map<String, Object> libraryStats() {
        return jdbc.queryForMap("""
                SELECT (SELECT count(*) FROM library.books)                                      AS titles,
                       (SELECT count(*) FROM library.copies WHERE circulation_status = 'active') AS copies,
                       (SELECT count(*) FROM library.v_active_loans)                             AS on_loan,
                       (SELECT count(*) FROM library.v_overdue_loans)                            AS overdue,
                       (SELECT count(*) FROM library.v_copy_status WHERE state = 'available')    AS on_shelf,
                       (SELECT count(*) FROM library.reservations WHERE status = 'pending')      AS pending_holds
                """);
    }
}
