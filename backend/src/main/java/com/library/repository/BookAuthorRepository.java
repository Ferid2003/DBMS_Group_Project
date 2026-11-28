package com.library.repository;

import com.library.entity.BookAuthor;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import java.util.List;

public interface BookAuthorRepository extends JpaRepository<BookAuthor, BookAuthor.Key> {

    @Query("select ba from BookAuthor ba join fetch ba.author where ba.book.bookId = :bookId order by ba.authorOrder")
    List<BookAuthor> findAuthorsOfBook(@Param("bookId") Integer bookId);
}
