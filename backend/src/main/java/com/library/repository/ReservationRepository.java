package com.library.repository;

import com.library.entity.Reservation;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import java.time.OffsetDateTime;
import java.util.List;

public interface ReservationRepository extends JpaRepository<Reservation, Integer> {

    /** All holds of a member: active ones first, then the newest. */
    @Query("""
           select r from Reservation r join fetch r.book
           where r.member.memberId = :memberId
           order by case when r.status in ('ready', 'pending') then 0 else 1 end, r.reservedAt desc""")
    List<Reservation> findByMember(@Param("memberId") Integer memberId);

    @Query("""
           select r from Reservation r
           where r.member.memberId = :memberId and r.book.bookId = :bookId
             and r.status in ('pending', 'ready')""")
    List<Reservation> findActive(@Param("memberId") Integer memberId, @Param("bookId") Integer bookId);

    /** Place in the queue = pending holds for the same book placed earlier, plus one. */
    @Query("""
           select count(r) + 1 from Reservation r
           where r.book.bookId = :bookId and r.status = 'pending' and r.reservedAt < :reservedAt""")
    long queuePosition(@Param("bookId") Integer bookId, @Param("reservedAt") OffsetDateTime reservedAt);
}
