package com.library.entity;

import jakarta.persistence.*;

/** Table publishers. */
@Entity
@Table(name = "publishers")
public class Publisher {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "publisher_id")
    private Integer publisherId;

    private String name;
    private String city;
    private String country;

    public Integer getPublisherId() { return publisherId; }
    public String getName() { return name; }
    public String getCity() { return city; }
    public String getCountry() { return country; }
}
