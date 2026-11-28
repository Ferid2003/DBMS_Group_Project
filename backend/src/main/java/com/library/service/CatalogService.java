package com.library.service;

import com.library.entity.*;
import com.library.repository.*;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import java.time.LocalDate;
import java.util.*;
import java.util.stream.Collectors;

/** Finding books: search, categories, the book page and the home-page numbers. */
@Service
public class CatalogService {

    private final BookCatalogViewRepository catalog;
    private final CategoryRepository categories;
    private final BookAuthorRepository bookAuthors;
    private final CopyStatusViewRepository copies;
    private final ActiveLoanViewRepository activeLoans;
    private final ReservationRepository reservations;
    private final CirculationRepository circulation;

    public CatalogService(BookCatalogViewRepository catalog, CategoryRepository categories,
                          BookAuthorRepository bookAuthors, CopyStatusViewRepository copies,
                          ActiveLoanViewRepository activeLoans, ReservationRepository reservations,
                          CirculationRepository circulation) {
        this.catalog = catalog;
        this.categories = categories;
        this.bookAuthors = bookAuthors;
        this.copies = copies;
        this.activeLoans = activeLoans;
        this.reservations = reservations;
        this.circulation = circulation;
    }

    public record CategoryDto(Integer categoryId, String name) { }

    public record BookCard(Integer bookId, String title, String authors, String category, Short publicationYear,
                           String shelfCode, int totalCopies, int availableCopies, int onLoanCopies,
                           int onHoldCopies, int pendingHolds, LocalDate nextDueOn,
                           boolean borrowedByMe, String myHoldStatus) { }

    public record AuthorDto(String name, Short birthYear, String nationality) { }

    public record CopyDto(Integer copyId, String barcode, String shelfCode, String condition, String state,
                          LocalDate dueOn) { }

    public record BorrowerDto(Integer loanId, String name, LocalDate dueOn, boolean overdue, int daysOverdue,
                              boolean mine, boolean canReturn) { }

    public record MyLoanDto(Integer loanId, LocalDate dueOn, int daysLeft, int renewals, boolean overdue) { }

    public record MyHoldDto(Integer reservationId, String status, LocalDate readyUntil, long position) { }

    public record BookDetail(BookCatalogView book, List<AuthorDto> authorList, List<CopyDto> copies,
                             List<BorrowerDto> borrowers, MyLoanDto myLoan, MyHoldDto myHold,
                             boolean canPlaceHold) { }

    @Transactional(readOnly = true)
    public List<CategoryDto> categories() {
        return categories.findAllByOrderByCategoryId().stream()
                .map(c -> new CategoryDto(c.getCategoryId(), c.getName()))
                .toList();
    }

    @Transactional(readOnly = true)
    public List<BookCard> search(String q, Integer categoryId, Member viewer) {
        String pattern = likePattern(q);
        List<BookCatalogView> rows = categoryId == null
                ? catalog.search(pattern)
                : catalog.searchInCategory(pattern, categoryId);

        Set<Integer> myBooks = activeLoans.findByMemberIdOrderByDueOnAsc(viewer.getMemberId()).stream()
                .map(ActiveLoanView::getBookId).collect(Collectors.toSet());
        Map<Integer, String> myHolds = new HashMap<>();
        for (Reservation r : reservations.findByMember(viewer.getMemberId())) {
            if (r.isActive()) myHolds.put(r.getBook().getBookId(), r.getStatus());
        }

        return rows.stream().map(b -> new BookCard(
                b.getBookId(), b.getTitle(), b.getAuthors(), b.getCategory(), b.getPublicationYear(),
                b.getShelfCode(), b.getTotalCopies(), b.getAvailableCopies(), b.getOnLoanCopies(),
                b.getOnHoldCopies(), b.getPendingHolds(), b.getNextDueOn(),
                myBooks.contains(b.getBookId()), myHolds.get(b.getBookId()))).toList();
    }

    @Transactional(readOnly = true)
    public BookDetail detail(int bookId, Member viewer) {
        BookCatalogView book = catalog.findById(bookId)
                .orElseThrow(() -> ApiException.notFound("This book is not in the catalog."));

        List<AuthorDto> authors = bookAuthors.findAuthorsOfBook(bookId).stream()
                .map(ba -> new AuthorDto(ba.getAuthor().getFullName(), ba.getAuthor().getBirthYear(),
                        ba.getAuthor().getNationality()))
                .toList();

        List<CopyDto> copyList = copies.findByBookIdOrderByCopyId(bookId).stream()
                .map(c -> new CopyDto(c.getCopyId(), c.getBarcode(), c.getShelfCode(), c.getCondition(),
                        c.getState(), c.getDueOn()))
                .toList();

        MyLoanDto myLoan = null;
        List<BorrowerDto> borrowers = new ArrayList<>();
        for (ActiveLoanView l : activeLoans.findByBookIdOrderByDueOnAsc(bookId)) {
            boolean mine = l.getMemberId().equals(viewer.getMemberId());
            borrowers.add(new BorrowerDto(l.getLoanId(),
                    AuthService.visibleName(viewer, l.getMemberId(), l.getMemberName()),
                    l.getDueOn(), l.getOverdue(), l.getDaysOverdue(), mine, mine || viewer.isLibrarian()));
            if (mine) {
                myLoan = new MyLoanDto(l.getLoanId(), l.getDueOn(), l.getDaysLeft(), l.getRenewals(), l.getOverdue());
            }
        }

        MyHoldDto myHold = reservations.findActive(viewer.getMemberId(), bookId).stream().findFirst()
                .map(r -> new MyHoldDto(r.getReservationId(), r.getStatus(), r.getReadyUntil(),
                        Reservation.PENDING.equals(r.getStatus())
                                ? reservations.queuePosition(bookId, r.getReservedAt()) : 0))
                .orElse(null);

        boolean canPlaceHold = book.getTotalCopies() > 0 && book.getAvailableCopies() == 0
                && myLoan == null && myHold == null;

        return new BookDetail(book, authors, copyList, borrowers, myLoan, myHold, canPlaceHold);
    }

    /** Numbers for "Today at a glance". */
    @Transactional(readOnly = true)
    public Map<String, Object> stats() {
        return circulation.libraryStats();
    }

    private static String likePattern(String q) {
        if (q == null || q.isBlank()) return "%";
        String safe = q.trim().toLowerCase(Locale.ROOT).replace("\\", "").replace("%", "").replace("_", "");
        return "%" + safe + "%";
    }
}
