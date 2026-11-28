package com.library.repository;

import com.library.entity.BookCatalogView;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import java.util.List;

/** Reads the view v_book_catalog. The pattern is a lower-case LIKE pattern such as "%dickens%". */
public interface BookCatalogViewRepository extends JpaRepository<BookCatalogView, Integer> {

    @Query("""
           select b from BookCatalogView b
           where lower(b.title) like :pattern or lower(b.authors) like :pattern
           order by b.title""")
    List<BookCatalogView> search(@Param("pattern") String pattern);

    @Query("""
           select b from BookCatalogView b
           where b.categoryId = :categoryId
             and (lower(b.title) like :pattern or lower(b.authors) like :pattern)
           order by b.title""")
    List<BookCatalogView> searchInCategory(@Param("pattern") String pattern, @Param("categoryId") Integer categoryId);
}
