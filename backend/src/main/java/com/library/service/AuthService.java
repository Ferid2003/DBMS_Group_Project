package com.library.service;

import com.library.entity.Member;
import com.library.entity.MemberAccountView;
import com.library.entity.MembershipType;
import com.library.repository.MemberAccountViewRepository;
import com.library.repository.MemberRepository;
import com.library.repository.MembershipTypeRepository;
import jakarta.servlet.http.HttpSession;
import jakarta.validation.constraints.*;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import java.util.List;
import java.util.Locale;

/**
 * The simplest possible login: e-mail + BCrypt password, and the member id
 * kept in the server-side HTTP session (cookie JSESSIONID). No OAuth, no JWT.
 */
@Service
public class AuthService {

    public static final String SESSION_KEY = "memberId";

    private final MemberRepository members;
    private final MembershipTypeRepository membershipTypes;
    private final MemberAccountViewRepository accounts;
    private final BCryptPasswordEncoder encoder = new BCryptPasswordEncoder();

    public AuthService(MemberRepository members, MembershipTypeRepository membershipTypes,
                       MemberAccountViewRepository accounts) {
        this.members = members;
        this.membershipTypes = membershipTypes;
        this.accounts = accounts;
    }

    public record RegisterRequest(
            @NotBlank(message = "Please type your full name.")
            @Size(min = 2, max = 100, message = "Please type your full name.") String fullName,
            @NotBlank(message = "Please type your email address.")
            @Email(message = "That does not look like an email address. Example: name@mail.com")
            @Size(max = 120) String email,
            @NotBlank(message = "Please choose a password.")
            @Size(min = 6, max = 72, message = "Please use at least 6 characters.") String password,
            @NotBlank(message = "Please type the password again.") String confirmPassword,
            @Pattern(regexp = "^$|^\\+?[0-9 ()-]{7,20}$", message = "Use digits only, for example +994 50 123 45 67.") String phone,
            @NotNull(message = "Please choose a card type.") Integer membershipTypeId) { }

    public record LoginRequest(
            @NotBlank(message = "Please type your email address.") String email,
            @NotBlank(message = "Please type your password.") String password) { }

    public record MembershipTypeDto(Integer membershipTypeId, String name, int maxActiveLoans,
                                    int loanPeriodDays, java.math.BigDecimal dailyFine) { }

    @Transactional
    public Member register(RegisterRequest r) {
        String email = normalizeEmail(r.email());
        if (members.existsByEmail(email)) {
            throw ApiException.conflict("email", "This email already has a library card. Try signing in.");
        }
        if (!r.password().equals(r.confirmPassword())) {
            throw ApiException.badRequest("confirmPassword", "The two passwords are not the same.");
        }
        MembershipType type = membershipTypes.findById(r.membershipTypeId())
                .orElseThrow(() -> ApiException.badRequest("membershipTypeId", "Please choose a card type."));
        String phone = (r.phone() == null || r.phone().isBlank()) ? null : r.phone().trim();
        Member m = new Member(r.fullName().trim(), email, encoder.encode(r.password()), phone, type);
        return members.saveAndFlush(m);   // CHECK constraints / UNIQUE run now, inside this transaction
    }

    @Transactional(readOnly = true)
    public Member authenticate(LoginRequest r) {
        Member m = members.findByEmail(normalizeEmail(r.email())).orElse(null);
        if (m == null || !encoder.matches(r.password(), m.getPasswordHash())) {
            throw ApiException.unauthorized("That email and password do not match our records.");
        }
        return m;
    }

    /** The signed-in member, or 401. */
    @Transactional(readOnly = true)
    public Member currentMember(HttpSession session) {
        Object id = session == null ? null : session.getAttribute(SESSION_KEY);
        if (!(id instanceof Integer memberId)) {
            throw ApiException.unauthorized("Please sign in first.");
        }
        return members.findById(memberId)
                .orElseThrow(() -> ApiException.unauthorized("Please sign in first."));
    }

    /** The signed-in librarian, or 403. */
    @Transactional(readOnly = true)
    public Member requireLibrarian(HttpSession session) {
        Member m = currentMember(session);
        if (!m.isLibrarian()) {
            throw ApiException.forbidden("Only librarians can do this.");
        }
        return m;
    }

    @Transactional(readOnly = true)
    public MemberAccountView account(int memberId) {
        return accounts.findById(memberId).orElseThrow(() -> ApiException.notFound("Member not found."));
    }

    @Transactional(readOnly = true)
    public List<MembershipTypeDto> membershipTypes() {
        return membershipTypes.findAll().stream()
                .sorted((a, b) -> a.getMembershipTypeId().compareTo(b.getMembershipTypeId()))
                .map(t -> new MembershipTypeDto(t.getMembershipTypeId(), t.getName(), t.getMaxActiveLoans(),
                        t.getLoanPeriodDays(), t.getDailyFine()))
                .toList();
    }

    static String normalizeEmail(String email) {
        return email == null ? "" : email.trim().toLowerCase(Locale.ROOT);
    }

    /** "Murad Hasanov" -> "Murad H." (how other members' names are shown). */
    public static String shortName(String fullName) {
        if (fullName == null || fullName.isBlank()) return "";
        String[] parts = fullName.trim().split("\\s+");
        return parts.length == 1 ? parts[0] : parts[0] + " " + parts[parts.length - 1].charAt(0) + ".";
    }

    /** Full name for librarians and for yourself, short name for everybody else. */
    public static String visibleName(Member viewer, Integer ownerId, String ownerFullName) {
        boolean full = viewer.isLibrarian() || viewer.getMemberId().equals(ownerId);
        return full ? ownerFullName : shortName(ownerFullName);
    }
}
