package com.library.repository;

import com.library.entity.MemberAccountView;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;

public interface MemberAccountViewRepository extends JpaRepository<MemberAccountView, Integer> {

    List<MemberAccountView> findAllByOrderByRoleDescFullNameAsc();
}
