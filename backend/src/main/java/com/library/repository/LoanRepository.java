package com.library.repository;

import com.library.entity.Loan;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import java.util.List;

public interface LoanRepository extends JpaRepository<Loan, Integer> {

    /** Returned loans of one member, newest first (the "reading history"). */
    @Query("""
           select l from Loan l
             join fetch l.copy c
             join fetch c.book
           where l.member.memberId = :memberId and l.returnedOn is not null
           order by l.returnedOn desc, l.loanId desc""")
    List<Loan> findHistory(@Param("memberId") Integer memberId);
}
