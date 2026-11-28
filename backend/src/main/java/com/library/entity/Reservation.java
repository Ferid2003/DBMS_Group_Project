package com.library.entity;

import jakarta.persistence.*;
import java.time.LocalDate;
import java.time.OffsetDateTime;

/** Table reservations (holds). Status: pending, ready, fulfilled, cancelled, expired. */
@Entity
@Table(name = "reservations")
public class Reservation {

    public static final String PENDING = "pending";
    public static final String READY = "ready";
    public static final String CANCELLED = "cancelled";

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "reservation_id")
    private Integer reservationId;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "book_id")
    private Book book;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "member_id")
    private Member member;

    @Column(name = "reserved_at")
    private OffsetDateTime reservedAt = OffsetDateTime.now();

    private String status = PENDING;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "copy_id")
    private Copy copy;

    @Column(name = "ready_until")
    private LocalDate readyUntil;

    protected Reservation() { }

    public Reservation(Book book, Member member) {
        this.book = book;
        this.member = member;
    }

    public boolean isActive() { return PENDING.equals(status) || READY.equals(status); }

    /** Cancelling releases the set-aside copy; the CHECK constraint allows copy_id to stay for history. */
    public void cancel() { this.status = CANCELLED; }

    public Integer getReservationId() { return reservationId; }
    public Book getBook() { return book; }
    public Member getMember() { return member; }
    public OffsetDateTime getReservedAt() { return reservedAt; }
    public String getStatus() { return status; }
    public Copy getCopy() { return copy; }
    public LocalDate getReadyUntil() { return readyUntil; }
}
