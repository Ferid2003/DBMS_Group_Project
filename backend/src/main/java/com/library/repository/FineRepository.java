package com.library.repository;

import com.library.entity.Fine;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import java.util.List;
import java.util.Optional;

public interface FineRepository extends JpaRepository<Fine, Integer> {

    /** Fines of one member: unpaid first, then the newest. */
    @Query("""
           select f from Fine f
             join fetch f.loan l
             join fetch l.copy c
             join fetch c.book
             join fetch l.member
           where l.member.memberId = :memberId
           order by case when f.paidOn is null then 0 else 1 end, f.issuedOn desc""")
    List<Fine> findByMember(@Param("memberId") Integer memberId);

    /** Every unpaid fine in the library (librarian desk). */
    @Query("""
           select f from Fine f
             join fetch f.loan l
             join fetch l.copy c
             join fetch c.book
             join fetch l.member
           where f.paidOn is null
           order by f.amount desc, f.issuedOn""")
    List<Fine> findUnpaid();

    @Query("select f from Fine f join fetch f.loan l join fetch l.member where f.fineId = :fineId")
    Optional<Fine> findWithMember(@Param("fineId") Integer fineId);
}
