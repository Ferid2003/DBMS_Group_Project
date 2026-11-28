-- =====================================================================
--  Old Reading Room - Library Management System
--  03_queries.sql : 16 meaningful queries on the base tables
--
--  Coverage: filtering (WHERE / ILIKE / BETWEEN), sorting, INNER JOIN,
--  LEFT / FULL OUTER JOIN, GROUP BY + aggregates, HAVING, scalar /
--  correlated / EXISTS / IN subqueries, CTEs and window functions.
--  Read-only: safe to run any number of times.
-- =====================================================================
SET client_encoding = 'UTF8';   -- the scripts are saved as UTF-8 (e.g. "Brontë")
SET search_path TO library, public;

-- ---------------------------------------------------------------------
-- Q1. Catalog search: every title whose title OR author matches "dickens",
--     with its authors, sorted by year.            [filter, INNER JOIN, sort]
-- ---------------------------------------------------------------------
SELECT b.book_id, b.title, a.full_name AS author, b.publication_year
FROM books b
JOIN book_authors ba ON ba.book_id = b.book_id
JOIN authors a       ON a.author_id = ba.author_id
WHERE b.title ILIKE '%dickens%' OR a.full_name ILIKE '%dickens%'
ORDER BY b.publication_year;

-- ---------------------------------------------------------------------
-- Q2. Every overdue loan, most overdue first, with the borrower's
--     contact details and the fine so far.     [4-table JOIN, date maths]
-- ---------------------------------------------------------------------
SELECT l.loan_id,
       b.title,
       c.barcode,
       m.full_name,
       m.phone,
       l.due_on,
       CURRENT_DATE - l.due_on                    AS days_overdue,
       (CURRENT_DATE - l.due_on) * mt.daily_fine  AS fine_so_far
FROM loans l
JOIN copies c            ON c.copy_id = l.copy_id
JOIN books b             ON b.book_id = c.book_id
JOIN members m           ON m.member_id = l.member_id
JOIN membership_types mt ON mt.membership_type_id = m.membership_type_id
WHERE l.returned_on IS NULL
  AND l.due_on < CURRENT_DATE
ORDER BY days_overdue DESC, b.title;

-- ---------------------------------------------------------------------
-- Q3. Copies on the shelf for each title (titles with none show 0).
--                                   [LEFT JOIN, NOT EXISTS, GROUP BY]
-- ---------------------------------------------------------------------
SELECT b.title,
       count(c.copy_id)                                        AS circulating_copies,
       count(c.copy_id) FILTER (WHERE NOT EXISTS (
             SELECT 1 FROM loans l
             WHERE l.copy_id = c.copy_id AND l.returned_on IS NULL)) AS on_shelf
FROM books b
LEFT JOIN copies c ON c.book_id = b.book_id AND c.circulation_status = 'active'
GROUP BY b.book_id, b.title
ORDER BY on_shelf, b.title;

-- ---------------------------------------------------------------------
-- Q4. Members who have never borrowed anything.     [LEFT JOIN anti-join]
-- ---------------------------------------------------------------------
SELECT m.member_id, m.full_name, m.role, m.joined_on
FROM members m
LEFT JOIN loans l ON l.member_id = m.member_id
WHERE l.loan_id IS NULL
ORDER BY m.full_name;

-- ---------------------------------------------------------------------
-- Q5. Titles that have never been lent out.          [NOT EXISTS subquery]
-- ---------------------------------------------------------------------
SELECT b.book_id, b.title, b.added_on
FROM books b
WHERE NOT EXISTS (
        SELECT 1
        FROM copies c
        JOIN loans l ON l.copy_id = c.copy_id
        WHERE c.book_id = b.book_id)
ORDER BY b.title;

-- ---------------------------------------------------------------------
-- Q6. Number of books per category - including empty categories -
--     and how many loans each category has had.  [LEFT JOINs, GROUP BY]
-- ---------------------------------------------------------------------
SELECT cat.name                    AS category,
       count(DISTINCT b.book_id)   AS titles,
       count(l.loan_id)            AS total_loans
FROM categories cat
LEFT JOIN books  b ON b.category_id = cat.category_id
LEFT JOIN copies c ON c.book_id = b.book_id
LEFT JOIN loans  l ON l.copy_id = c.copy_id
GROUP BY cat.category_id, cat.name
ORDER BY total_loans DESC, category;

-- ---------------------------------------------------------------------
-- Q7. Members owing more than 1 AZN in unpaid fines.  [GROUP BY + HAVING]
-- ---------------------------------------------------------------------
SELECT m.member_id, m.full_name, mt.name AS membership_type,
       count(f.fine_id)  AS unpaid_fines,
       sum(f.amount)     AS total_owed
FROM members m
JOIN membership_types mt ON mt.membership_type_id = m.membership_type_id
JOIN loans l             ON l.member_id = m.member_id
JOIN fines f             ON f.loan_id = l.loan_id
WHERE f.paid_on IS NULL
GROUP BY m.member_id, m.full_name, mt.name
HAVING sum(f.amount) > 1.00
ORDER BY total_owed DESC;

-- ---------------------------------------------------------------------
-- Q8. Authors with more than one title in the catalog.   [HAVING count]
-- ---------------------------------------------------------------------
SELECT a.full_name,
       count(*)                                         AS titles,
       string_agg(b.title, '; ' ORDER BY b.publication_year) AS books
FROM authors a
JOIN book_authors ba ON ba.author_id = a.author_id
JOIN books b         ON b.book_id = ba.book_id
GROUP BY a.author_id, a.full_name
HAVING count(*) > 1
ORDER BY titles DESC;

-- ---------------------------------------------------------------------
-- Q9. Top 5 most borrowed titles, with a rank.     [window function RANK]
-- ---------------------------------------------------------------------
SELECT *
FROM (
    SELECT b.title,
           count(l.loan_id)                              AS times_borrowed,
           RANK() OVER (ORDER BY count(l.loan_id) DESC)  AS popularity_rank
    FROM books b
    JOIN copies c ON c.book_id = b.book_id
    JOIN loans l  ON l.copy_id = c.copy_id
    GROUP BY b.book_id, b.title
) ranked
WHERE popularity_rank <= 5
ORDER BY popularity_rank, title;

-- ---------------------------------------------------------------------
-- Q10. Members who borrow more than the average member.
--                                       [subquery inside HAVING, CTE]
-- ---------------------------------------------------------------------
WITH loans_per_member AS (
    SELECT member_id, count(*) AS n
    FROM loans
    GROUP BY member_id
)
SELECT m.full_name, lpm.n AS loans_total,
       round((SELECT avg(n) FROM loans_per_member), 2) AS library_average
FROM loans_per_member lpm
JOIN members m ON m.member_id = lpm.member_id
WHERE lpm.n > (SELECT avg(n) FROM loans_per_member)
ORDER BY lpm.n DESC, m.full_name;

-- ---------------------------------------------------------------------
-- Q11. The hold queue: who is waiting for which book, and in what place.
--                               [ROW_NUMBER() OVER (PARTITION BY ...)]
-- ---------------------------------------------------------------------
SELECT b.title,
       m.full_name,
       r.reserved_at::DATE AS reserved_on,
       ROW_NUMBER() OVER (PARTITION BY r.book_id ORDER BY r.reserved_at) AS queue_position
FROM reservations r
JOIN books b   ON b.book_id = r.book_id
JOIN members m ON m.member_id = r.member_id
WHERE r.status = 'pending'
ORDER BY b.title, queue_position;

-- ---------------------------------------------------------------------
-- Q12. Fine income per membership type: collected vs still owed.
--                               [aggregate FILTER, 4-table JOIN]
-- ---------------------------------------------------------------------
SELECT mt.name                                                        AS membership_type,
       count(f.fine_id)                                               AS fines_issued,
       COALESCE(sum(f.amount) FILTER (WHERE f.paid_on IS NOT NULL), 0) AS collected,
       COALESCE(sum(f.amount) FILTER (WHERE f.paid_on IS NULL), 0)     AS outstanding
FROM membership_types mt
LEFT JOIN members m ON m.membership_type_id = mt.membership_type_id
LEFT JOIN loans l   ON l.member_id = m.member_id
LEFT JOIN fines f   ON f.loan_id = l.loan_id
GROUP BY mt.membership_type_id, mt.name
ORDER BY outstanding DESC;

-- ---------------------------------------------------------------------
-- Q13. Audit: every late return should have exactly one overdue fine.
--      FULL OUTER JOIN shows late returns without a fine AND overdue
--      fines without a late return (both lists should be empty).
--                                                  [FULL OUTER JOIN]
-- ---------------------------------------------------------------------
SELECT late.loan_id                AS late_loan,
       late.days_late,
       f.fine_id,
       f.days_late                 AS fined_days,
       CASE
           WHEN f.fine_id IS NULL      THEN 'MISSING FINE'
           WHEN late.loan_id IS NULL   THEN 'FINE WITHOUT LATE RETURN'
           WHEN late.days_late <> f.days_late THEN 'WRONG NUMBER OF DAYS'
           ELSE 'ok'
       END                         AS audit_result
FROM (SELECT loan_id, returned_on - due_on AS days_late
        FROM loans
       WHERE returned_on > due_on) late
FULL OUTER JOIN (SELECT * FROM fines WHERE reason = 'overdue') f
             ON f.loan_id = late.loan_id
ORDER BY audit_result DESC, COALESCE(late.loan_id, f.loan_id);

-- ---------------------------------------------------------------------
-- Q14. Monthly circulation: loans started per month and how many came
--      back late.                           [date_trunc, GROUP BY, %]
-- ---------------------------------------------------------------------
SELECT to_char(date_trunc('month', loaned_on), 'YYYY-MM')               AS month,
       count(*)                                                          AS loans_started,
       count(*) FILTER (WHERE returned_on > due_on)                      AS returned_late,
       round(100.0 * count(*) FILTER (WHERE returned_on > due_on) / count(*), 1) AS pct_late
FROM loans
GROUP BY date_trunc('month', loaned_on)
ORDER BY month;

-- ---------------------------------------------------------------------
-- Q15. Members whose card expires in the next 60 days, or already has.
--                                         [BETWEEN-style date filter]
-- ---------------------------------------------------------------------
SELECT full_name, email, membership_expires_on,
       membership_expires_on - CURRENT_DATE AS days_left
FROM members
WHERE role = 'member'
  AND membership_expires_on <= CURRENT_DATE + 60
ORDER BY membership_expires_on;

-- ---------------------------------------------------------------------
-- Q16. Titles published in the 19th century that are in "Fiction" and
--      are fully lent out right now.             [IN subquery + ALL]
-- ---------------------------------------------------------------------
SELECT b.title, b.publication_year
FROM books b
WHERE b.publication_year BETWEEN 1801 AND 1900
  AND b.category_id IN (SELECT category_id FROM categories WHERE name = 'Fiction')
  AND TRUE = ALL (
        SELECT EXISTS (SELECT 1 FROM loans l
                        WHERE l.copy_id = c.copy_id AND l.returned_on IS NULL)
        FROM copies c
        WHERE c.book_id = b.book_id AND c.circulation_status = 'active')
  AND EXISTS (SELECT 1 FROM copies c WHERE c.book_id = b.book_id AND c.circulation_status = 'active')
ORDER BY b.publication_year;
