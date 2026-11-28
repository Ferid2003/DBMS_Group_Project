package com.library.entity;

import jakarta.persistence.*;
import org.hibernate.annotations.Immutable;
import java.time.LocalDate;

/** Read-only mapping of the view v_book_catalog (one row per title with live copy counts). */
@Entity
@Immutable
@Table(name = "v_book_catalog")
public class BookCatalogView {

    @Id
    @Column(name = "book_id")
    private Integer bookId;

    private String isbn;
    private String title;
    private String authors;

    @Column(name = "category_id")
    private Integer categoryId;

    private String category;
    private String publisher;

    @Column(name = "publication_year")
    private Short publicationYear;

    private Short pages;
    private String language;
    private String summary;

    @Column(name = "shelf_code")
    private String shelfCode;

    @Column(name = "total_copies")
    private Integer totalCopies;

    @Column(name = "available_copies")
    private Integer availableCopies;

    @Column(name = "on_loan_copies")
    private Integer onLoanCopies;

    @Column(name = "on_hold_copies")
    private Integer onHoldCopies;

    @Column(name = "next_due_on")
    private LocalDate nextDueOn;

    @Column(name = "pending_holds")
    private Integer pendingHolds;

    public Integer getBookId() { return bookId; }
    public String getIsbn() { return isbn; }
    public String getTitle() { return title; }
    public String getAuthors() { return authors; }
    public Integer getCategoryId() { return categoryId; }
    public String getCategory() { return category; }
    public String getPublisher() { return publisher; }
    public Short getPublicationYear() { return publicationYear; }
    public Short getPages() { return pages; }
    public String getLanguage() { return language; }
    public String getSummary() { return summary; }
    public String getShelfCode() { return shelfCode; }
    public Integer getTotalCopies() { return totalCopies; }
    public Integer getAvailableCopies() { return availableCopies; }
    public Integer getOnLoanCopies() { return onLoanCopies; }
    public Integer getOnHoldCopies() { return onHoldCopies; }
    public LocalDate getNextDueOn() { return nextDueOn; }
    public Integer getPendingHolds() { return pendingHolds; }
}
