package com.library.repository;

import com.library.entity.CopyStatusView;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;

public interface CopyStatusViewRepository extends JpaRepository<CopyStatusView, Integer> {

    List<CopyStatusView> findByBookIdOrderByCopyId(Integer bookId);
}
