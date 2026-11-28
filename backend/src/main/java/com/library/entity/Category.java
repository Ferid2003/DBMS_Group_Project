package com.library.entity;

import jakarta.persistence.*;

/** Table categories (catalog sections). */
@Entity
@Table(name = "categories")
public class Category {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "category_id")
    private Integer categoryId;

    private String name;
    private String description;

    public Integer getCategoryId() { return categoryId; }
    public String getName() { return name; }
    public String getDescription() { return description; }
}
