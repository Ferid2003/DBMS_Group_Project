package com.library.entity;

import jakarta.persistence.*;
import java.math.BigDecimal;
import java.time.LocalDate;

/** Table copies: a physical item. Its availability comes from {@link CopyStatusView}. */
@Entity
@Table(name = "copies")
public class Copy {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "copy_id")
    private Integer copyId;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "book_id")
    private Book book;

    private String barcode;

    @Column(name = "shelf_code")
    private String shelfCode;

    @Column(name = "acquired_on")
    private LocalDate acquiredOn;

    private BigDecimal price;

    @Column(name = "condition")
    private String condition;

    @Column(name = "circulation_status")
    private String circulationStatus;

    public Integer getCopyId() { return copyId; }
    public Book getBook() { return book; }
    public String getBarcode() { return barcode; }
    public String getShelfCode() { return shelfCode; }
    public LocalDate getAcquiredOn() { return acquiredOn; }
    public BigDecimal getPrice() { return price; }
    public String getCondition() { return condition; }
    public String getCirculationStatus() { return circulationStatus; }
}
