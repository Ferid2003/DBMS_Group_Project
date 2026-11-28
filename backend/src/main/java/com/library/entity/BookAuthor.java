package com.library.entity;

import jakarta.persistence.*;
import java.io.Serializable;
import java.util.Objects;

@Entity
@Table(name = "book_authors")
public class BookAuthor {

    @EmbeddedId
    private Key id;

    @MapsId("bookId")
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "book_id")
    private Book book;

    @MapsId("authorId")
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "author_id")
    private Author author;

    @Column(name = "author_order")
    private Short authorOrder;

    public Key getId() { return id; }
    public Book getBook() { return book; }
    public Author getAuthor() { return author; }
    public Short getAuthorOrder() { return authorOrder; }

    @Embeddable
    public static class Key implements Serializable {
        @Column(name = "book_id")
        private Integer bookId;
        @Column(name = "author_id")
        private Integer authorId;

        protected Key() { }

        @Override
        public boolean equals(Object o) {
            return o instanceof Key k && Objects.equals(bookId, k.bookId) && Objects.equals(authorId, k.authorId);
        }

        @Override
        public int hashCode() { return Objects.hash(bookId, authorId); }
    }
}
