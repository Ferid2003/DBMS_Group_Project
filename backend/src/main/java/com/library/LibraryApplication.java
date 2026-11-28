package com.library;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;

/**
 * Old Reading Room - library management system.
 * Layers: controller (HTTP) -> service (rules, transactions) -> repository (SQL) -> entity (tables/views).
 * The UI is plain HTML/CSS/JS served from src/main/resources/static.
 */
@SpringBootApplication
public class LibraryApplication {

    public static void main(String[] args) {
        SpringApplication.run(LibraryApplication.class, args);
    }
}
