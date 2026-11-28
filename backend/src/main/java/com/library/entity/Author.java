package com.library.entity;

import jakarta.persistence.*;

/** Table authors. */
@Entity
@Table(name = "authors")
public class Author {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "author_id")
    private Integer authorId;

    @Column(name = "full_name")
    private String fullName;

    @Column(name = "birth_year")
    private Short birthYear;

    private String nationality;

    public Integer getAuthorId() { return authorId; }
    public String getFullName() { return fullName; }
    public Short getBirthYear() { return birthYear; }
    public String getNationality() { return nationality; }
}
