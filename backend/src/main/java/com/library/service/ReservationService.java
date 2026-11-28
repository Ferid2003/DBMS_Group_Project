package com.library.service;

import com.library.entity.Book;
import com.library.entity.Member;
import com.library.entity.Reservation;
import com.library.repository.BookRepository;
import com.library.repository.CirculationRepository;
import com.library.repository.ReservationRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import java.time.LocalDate;
import java.time.OffsetDateTime;
import java.util.List;

/** Holds (reservations): place, cancel, list. When a hold may be placed is decided by a DB trigger. */
@Service
public class ReservationService {

    private final ReservationRepository reservations;
    private final BookRepository books;
    private final CirculationRepository circulation;

    public ReservationService(ReservationRepository reservations, BookRepository books,
                              CirculationRepository circulation) {
        this.reservations = reservations;
        this.books = books;
        this.circulation = circulation;
    }

    public record HoldRow(Integer reservationId, Integer bookId, String title, String status,
                          OffsetDateTime reservedAt, LocalDate readyUntil, long position) { }

    @Transactional(readOnly = true)
    public List<HoldRow> mine(Member viewer) {
        return reservations.findByMember(viewer.getMemberId()).stream().map(this::toRow).toList();
    }

    @Transactional
    public HoldRow place(int bookId, Member viewer) {
        Book book = books.findById(bookId)
                .orElseThrow(() -> ApiException.notFound("This book is not in the catalog."));
        // saveAndFlush sends the INSERT now, so trg_reservations_before_insert runs inside this transaction
        Reservation r = reservations.saveAndFlush(new Reservation(book, viewer));
        return toRow(r);
    }

    @Transactional
    public HoldRow cancel(int reservationId, Member viewer) {
        Reservation r = reservations.findById(reservationId)
                .orElseThrow(() -> ApiException.notFound("This hold does not exist."));
        if (!viewer.isLibrarian() && !r.getMember().getMemberId().equals(viewer.getMemberId())) {
            throw ApiException.forbidden("You can only cancel your own holds.");
        }
        if (!r.isActive()) {
            throw ApiException.badRequest("This hold is no longer active.");
        }
        boolean wasReady = Reservation.READY.equals(r.getStatus());
        Integer copyId = r.getCopy() == null ? null : r.getCopy().getCopyId();
        r.cancel();
        reservations.saveAndFlush(r);
        if (wasReady && copyId != null) {
            circulation.promoteNextReservation(copyId);   // the set-aside copy goes to the next person waiting
        }
        return toRow(r);
    }

    private HoldRow toRow(Reservation r) {
        long position = Reservation.PENDING.equals(r.getStatus())
                ? reservations.queuePosition(r.getBook().getBookId(), r.getReservedAt()) : 0;
        return new HoldRow(r.getReservationId(), r.getBook().getBookId(), r.getBook().getTitle(), r.getStatus(),
                r.getReservedAt(), r.getReadyUntil(), position);
    }
}
