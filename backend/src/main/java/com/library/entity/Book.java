package com.library.entity;

import jakarta.persistence.*;
import java.time.LocalDate;

/** Table books: a title (bibliographic record). Physical items are {@link Copy}. */
@Entity
@Table(name = "books")
public class Book {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "book_id")
    private Integer bookId;

    private String isbn;
    private String title;

    @Column(name = "publication_year")
    private Short publicationYear;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "category_id")
    private Category category;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "publisher_id")
    private Publisher publisher;

    private String language;
    private Short pages;
    private String summary;

    @Column(name = "added_on")
    private LocalDate addedOn;

    public Integer getBookId() { return bookId; }
    public String getIsbn() { return isbn; }
    public String getTitle() { return title; }
    public Short getPublicationYear() { return publicationYear; }
    public Category getCategory() { return category; }
    public Publisher getPublisher() { return publisher; }
    public String getLanguage() { return language; }
    public Short getPages() { return pages; }
    public String getSummary() { return summary; }
    public LocalDate getAddedOn() { return addedOn; }
}
