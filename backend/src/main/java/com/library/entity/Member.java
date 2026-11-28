package com.library.entity;

import jakarta.persistence.*;
import java.time.LocalDate;

/** Table members: card holders and librarians. */
@Entity
@Table(name = "members")
public class Member {

    public static final String ROLE_MEMBER = "member";
    public static final String ROLE_LIBRARIAN = "librarian";

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "member_id")
    private Integer memberId;

    @Column(name = "full_name")
    private String fullName;

    private String email;

    @Column(name = "password_hash")
    private String passwordHash;

    private String phone;

    private String role = ROLE_MEMBER;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "membership_type_id")
    private MembershipType membershipType;

    private String status = "active";

    @Column(name = "joined_on")
    private LocalDate joinedOn = LocalDate.now();

    @Column(name = "membership_expires_on")
    private LocalDate membershipExpiresOn = LocalDate.now().plusDays(365);

    protected Member() { }

    public Member(String fullName, String email, String passwordHash, String phone, MembershipType type) {
        this.fullName = fullName;
        this.email = email;
        this.passwordHash = passwordHash;
        this.phone = phone;
        this.membershipType = type;
    }

    public boolean isLibrarian() { return ROLE_LIBRARIAN.equals(role); }

    public Integer getMemberId() { return memberId; }
    public String getFullName() { return fullName; }
    public String getEmail() { return email; }
    public String getPasswordHash() { return passwordHash; }
    public String getPhone() { return phone; }
    public String getRole() { return role; }
    public MembershipType getMembershipType() { return membershipType; }
    public String getStatus() { return status; }
    public LocalDate getJoinedOn() { return joinedOn; }
    public LocalDate getMembershipExpiresOn() { return membershipExpiresOn; }

    public void setStatus(String status) { this.status = status; }
}
