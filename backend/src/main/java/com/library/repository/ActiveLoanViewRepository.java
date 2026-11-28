package com.library.repository;

import com.library.entity.ActiveLoanView;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;

public interface ActiveLoanViewRepository extends JpaRepository<ActiveLoanView, Integer> {

    List<ActiveLoanView> findAllByOrderByDueOnAscTitleAsc();

    List<ActiveLoanView> findByOverdueTrueOrderByDaysOverdueDescTitleAsc();

    List<ActiveLoanView> findByMemberIdOrderByDueOnAsc(Integer memberId);

    List<ActiveLoanView> findByBookIdOrderByDueOnAsc(Integer bookId);
}
