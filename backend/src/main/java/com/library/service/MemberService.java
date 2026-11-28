package com.library.service;

import com.library.entity.Member;
import com.library.entity.MemberAccountView;
import com.library.repository.MemberAccountViewRepository;
import com.library.repository.MemberRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import java.util.List;

/** Librarian tools for member cards. */
@Service
public class MemberService {

    private final MemberRepository members;
    private final MemberAccountViewRepository accounts;

    public MemberService(MemberRepository members, MemberAccountViewRepository accounts) {
        this.members = members;
        this.accounts = accounts;
    }

    @Transactional(readOnly = true)
    public List<MemberAccountView> list() {
        return accounts.findAllByOrderByRoleDescFullNameAsc();
    }

    /** Suspend or reinstate a member's card ("active" / "suspended"). */
    @Transactional
    public MemberAccountView setStatus(int memberId, String status, Member librarian) {
        if (!"active".equals(status) && !"suspended".equals(status)) {
            throw ApiException.badRequest("Status must be 'active' or 'suspended'.");
        }
        Member m = members.findById(memberId).orElseThrow(() -> ApiException.notFound("Member not found."));
        if (m.isLibrarian()) {
            throw ApiException.badRequest("Librarian cards cannot be suspended here.");
        }
        m.setStatus(status);
        members.saveAndFlush(m);
        return accounts.findById(memberId).orElseThrow();
    }
}
