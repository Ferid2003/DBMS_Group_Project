package com.library.controller;

import com.library.service.AuthService;
import com.library.service.CatalogService;
import jakarta.servlet.http.HttpSession;
import org.springframework.web.bind.annotation.*;
import java.util.List;
import java.util.Map;

/** Catalog search, book page, categories and home-page numbers. */
@RestController
@RequestMapping("/api")
public class CatalogController {

    private final CatalogService catalog;
    private final AuthService auth;

    public CatalogController(CatalogService catalog, AuthService auth) {
        this.catalog = catalog;
        this.auth = auth;
    }

    @GetMapping("/categories")
    public List<CatalogService.CategoryDto> categories(HttpSession session) {
        auth.currentMember(session);
        return catalog.categories();
    }

    @GetMapping("/books")
    public List<CatalogService.BookCard> books(@RequestParam(required = false) String q,
                                               @RequestParam(required = false) Integer categoryId,
                                               HttpSession session) {
        return catalog.search(q, categoryId, auth.currentMember(session));
    }

    @GetMapping("/books/{bookId}")
    public CatalogService.BookDetail book(@PathVariable int bookId, HttpSession session) {
        return catalog.detail(bookId, auth.currentMember(session));
    }

    @GetMapping("/stats")
    public Map<String, Object> stats(HttpSession session) {
        auth.currentMember(session);
        return catalog.stats();
    }
}
