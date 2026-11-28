-- =====================================================================
--  Old Reading Room - Library Management System
--  05_tests.sql : business-rule tests, valid/invalid inserts & updates,
--                 COMMIT / ROLLBACK / SAVEPOINT demonstrations
--
--  Requires 01, 02 and 04 to have been run.
--  The test parts (1 and 2) never change the data: every statement runs
--  inside a sub-transaction that is rolled back. Part 3 (transactions)
--  commits one loan and then commits its return, so the shelves end up
--  exactly as they started.
--
--  Tip: in psql every result is printed. In pgAdmin, run each PART on
--  its own (select it, press F5) to see its result grid.
-- =====================================================================
SET client_encoding = 'UTF8';   -- the scripts are saved as UTF-8 (e.g. "Brontë")
SET search_path TO library, public;

-- ---------------------------------------------------------------------
-- Test helpers (temporary: they disappear when the session ends)
-- ---------------------------------------------------------------------

-- Runs the statements; PASS if PostgreSQL REJECTS them. Always undone.
CREATE OR REPLACE FUNCTION pg_temp.expect_fail(p_stmts TEXT[])
RETURNS TEXT
LANGUAGE plpgsql
AS $$
DECLARE
    s TEXT;
BEGIN
    BEGIN
        FOREACH s IN ARRAY p_stmts LOOP
            EXECUTE s;
        END LOOP;
        RAISE EXCEPTION 'FAIL - the statement was accepted (changes undone)' USING ERRCODE = 'TSTOK';
    EXCEPTION
        WHEN SQLSTATE 'TSTOK' THEN RETURN SQLERRM;
        WHEN OTHERS THEN RETURN 'PASS - rejected [' || SQLSTATE || '] ' || SQLERRM;
    END;
END;
$$;

-- Runs the statements; PASS if they are ACCEPTED and p_check is true.
-- The changes are always rolled back afterwards.
CREATE OR REPLACE FUNCTION pg_temp.expect_ok(p_stmts TEXT[], p_check TEXT DEFAULT 'SELECT true')
RETURNS TEXT
LANGUAGE plpgsql
AS $$
DECLARE
    s   TEXT;
    ok  BOOLEAN;
BEGIN
    BEGIN
        FOREACH s IN ARRAY p_stmts LOOP
            EXECUTE s;
        END LOOP;
        EXECUTE p_check INTO ok;
        IF ok THEN
            RAISE EXCEPTION 'PASS - accepted, result verified (then rolled back)' USING ERRCODE = 'TSTOK';
        ELSE
            RAISE EXCEPTION 'FAIL - accepted, but the check query returned false' USING ERRCODE = 'TSTOK';
        END IF;
    EXCEPTION
        WHEN SQLSTATE 'TSTOK' THEN RETURN SQLERRM;
        WHEN OTHERS THEN RETURN 'FAIL - rejected [' || SQLSTATE || '] ' || SQLERRM;
    END;
END;
$$;

-- =====================================================================
-- PART 1 - Constraint tests (PK, FK, UNIQUE, NOT NULL, CHECK)
-- =====================================================================
SELECT t.id, t.expect, t.description,
       CASE t.expect WHEN 'reject' THEN pg_temp.expect_fail(t.stmts)
                     ELSE pg_temp.expect_ok(t.stmts, t.chk) END AS result
FROM (VALUES
 -- ---------- invalid ----------
 ('C01', 'reject', 'UNIQUE: second book with an existing ISBN',
   ARRAY[$q$INSERT INTO books (isbn, title, publication_year, category_id) VALUES ('9780141439518', 'Copy of P&P', 1813, 1)$q$], NULL),
 ('C02', 'reject', 'CHECK: ISBN with a wrong check digit',
   ARRAY[$q$INSERT INTO books (isbn, title, publication_year, category_id) VALUES ('9780141439519', 'Bad ISBN', 2000, 1)$q$], NULL),
 ('C03', 'reject', 'FK: book in a category that does not exist',
   ARRAY[$q$INSERT INTO books (isbn, title, publication_year, category_id) VALUES ('9780140449266', 'Orphan book', 2000, 999)$q$], NULL),
 ('C04', 'reject', 'NOT NULL: book without a title',
   ARRAY[$q$INSERT INTO books (isbn, title, publication_year, category_id) VALUES ('9780140449266', NULL, 2000, 1)$q$], NULL),
 ('C05', 'reject', 'CHECK: publication year 3000',
   ARRAY[$q$INSERT INTO books (isbn, title, publication_year, category_id) VALUES ('9780140449266', 'From the future', 3000, 1)$q$], NULL),
 ('C06', 'reject', 'UNIQUE (+ normalising trigger): same e-mail in capitals',
   ARRAY[$q$INSERT INTO members (full_name, email, password_hash, membership_type_id) VALUES ('Leyla Two', 'LEYLA.ALIYEVA@EXAMPLE.COM', 'x', 1)$q$], NULL),
 ('C07', 'reject', 'CHECK: e-mail without @',
   ARRAY[$q$INSERT INTO members (full_name, email, password_hash, membership_type_id) VALUES ('No Mail', 'not-an-email', 'x', 1)$q$], NULL),
 ('C08', 'reject', 'CHECK: unknown role "admin"',
   ARRAY[$q$INSERT INTO members (full_name, email, password_hash, membership_type_id, role) VALUES ('Admin', 'admin@example.com', 'x', 1, 'admin')$q$], NULL),
 ('C09', 'reject', 'CHECK: membership type allowing 0 loans',
   ARRAY[$q$INSERT INTO membership_types (name, max_active_loans, loan_period_days, daily_fine) VALUES ('Ghost', 0, 14, 0.10)$q$], NULL),
 ('C10', 'reject', 'CHECK: barcode in the wrong format',
   ARRAY[$q$INSERT INTO copies (book_id, barcode, shelf_code) VALUES (1, 'ABC123', 'F-12')$q$], NULL),
 ('C11', 'reject', 'CHECK: loan due before it was lent',
   ARRAY[$q$INSERT INTO loans (copy_id, member_id, loaned_on, due_on) VALUES (1, 1, CURRENT_DATE, CURRENT_DATE - 1)$q$], NULL),
 ('C12', 'reject', 'CHECK: fine with a negative amount',
   ARRAY[$q$INSERT INTO fines (loan_id, reason, days_late, amount) VALUES (17, 'overdue', 2, -1.00)$q$], NULL),
 ('C13', 'reject', 'CHECK: hold marked ready but no copy set aside',
   ARRAY[$q$UPDATE reservations SET status = 'ready' WHERE reservation_id = 1$q$], NULL),
 ('C14', 'reject', 'PK: the same author twice on one book',
   ARRAY[$q$INSERT INTO book_authors (book_id, author_id, author_order) VALUES (1, 1, 2)$q$], NULL),
 ('C15', 'reject', 'FK RESTRICT: delete a member who has loans',
   ARRAY[$q$DELETE FROM members WHERE member_id = 1$q$], NULL),
 ('C16', 'reject', 'FK RESTRICT: delete a category that still has books',
   ARRAY[$q$DELETE FROM categories WHERE name = 'Fiction'$q$], NULL),
 ('C17', 'reject', 'Partial UNIQUE index on its own (trigger switched off): two open loans for one copy',
   ARRAY[$q$ALTER TABLE loans DISABLE TRIGGER loans_before_insert$q$,
         $q$INSERT INTO loans (copy_id, member_id, due_on) VALUES (3, 4, CURRENT_DATE + 14)$q$], NULL),
 -- ---------- valid ----------
 ('C18', 'accept', 'Valid new book with a correct ISBN-13',
   ARRAY[$q$INSERT INTO books (isbn, title, publication_year, category_id, publisher_id) VALUES ('9780143104957', 'The Iliad', -750, 1, 1)$q$],
   $q$SELECT EXISTS (SELECT 1 FROM books WHERE isbn = '9780143104957')$q$),
 ('C19', 'accept', 'Valid member: e-mail and spaces are normalised by the trigger',
   ARRAY[$q$INSERT INTO members (full_name, email, password_hash, membership_type_id) VALUES ('  Aynur   Mammadli ', '  Aynur.M@Example.COM ', 'x', 1)$q$],
   $q$SELECT full_name = 'Aynur Mammadli' AND email = 'aynur.m@example.com' FROM members WHERE email = 'aynur.m@example.com'$q$),
 ('C20', 'accept', 'Valid copy for an existing book',
   ARRAY[$q$INSERT INTO copies (book_id, barcode, shelf_code, price) VALUES (11, 'LIB-000099', 'F-21', 13.00)$q$],
   $q$SELECT state = 'available' FROM v_copy_status WHERE barcode = 'LIB-000099'$q$),
 ('C21', 'accept', 'Valid update: book moved to another shelf',
   ARRAY[$q$UPDATE copies SET shelf_code = 'F-13' WHERE copy_id = 1$q$],
   $q$SELECT shelf_code = 'F-13' FROM copies WHERE copy_id = 1$q$)
) AS t(id, expect, description, stmts, chk)
ORDER BY t.id;

-- =====================================================================
-- PART 2 - Business-rule tests (triggers and workflow functions)
--   member 1  Leyla   : Student, 2 of 3 loans, no fines      -> can borrow
--   member 2  Murad   : has an overdue book                   -> blocked
--   member 8  Tural   : Frankenstein (copy 5) is set aside for him
--   member 12 Orkhan  : suspended
--   member 14 Farid   : card expired
--   member 16 Javid   : 6.00 AZN unpaid, limit 5.00          -> blocked
-- =====================================================================
SELECT t.id, t.rule, t.expect, t.description,
       CASE t.expect WHEN 'reject' THEN pg_temp.expect_fail(t.stmts)
                     ELSE pg_temp.expect_ok(t.stmts, t.chk) END AS result
FROM (VALUES
 -- ---------- invalid ----------
 ('B01', 'BR1',  'reject', 'Lend a copy that is already out (Moby-Dick copy 3)',
   ARRAY[$q$INSERT INTO loans (copy_id, member_id) VALUES (3, 3)$q$], NULL),
 ('B02', 'BR2',  'reject', 'Lend a copy that is in repair (copy 37)',
   ARRAY[$q$INSERT INTO loans (copy_id, member_id) VALUES (37, 3)$q$], NULL),
 ('B03', 'BR3',  'reject', 'Lend the Frankenstein copy set aside for Tural to Leyla',
   ARRAY[$q$INSERT INTO loans (copy_id, member_id) VALUES (5, 1)$q$], NULL),
 ('B04', 'BR4',  'reject', 'Suspended member borrows',
   ARRAY[$q$SELECT fn_checkout(12, 1)$q$], NULL),
 ('B05', 'BR4',  'reject', 'Member with an expired card borrows',
   ARRAY[$q$SELECT fn_checkout(14, 1)$q$], NULL),
 ('B06', 'BR5',  'reject', 'Leyla takes a 3rd book (ok) and then a 4th (over the Student limit of 3)',
   ARRAY[$q$SELECT fn_checkout(1, 1)$q$, $q$SELECT fn_checkout(1, 4)$q$], NULL),
 ('B07', 'BR6',  'reject', 'Member with an overdue book borrows another',
   ARRAY[$q$SELECT fn_checkout(2, 1)$q$], NULL),
 ('B08', 'BR7',  'reject', 'Member whose unpaid fines are over the limit borrows',
   ARRAY[$q$SELECT fn_checkout(16, 1)$q$], NULL),
 ('B09', 'BR12', 'reject', 'Hold on a book that is on the shelf (Pride and Prejudice)',
   ARRAY[$q$INSERT INTO reservations (book_id, member_id) VALUES (1, 1)$q$], NULL),
 ('B10', 'BR12', 'reject', 'Hold on a book the member already has (Leyla, Wuthering Heights)',
   ARRAY[$q$INSERT INTO reservations (book_id, member_id) VALUES (10, 1)$q$], NULL),
 ('B11', 'BR12', 'reject', 'Second active hold on the same book (Narmin, Database System Concepts)',
   ARRAY[$q$INSERT INTO reservations (book_id, member_id) VALUES (18, 13)$q$], NULL),
 ('B12', 'BR11', 'reject', 'Renew an overdue loan',
   ARRAY[$q$SELECT fn_renew_loan(1)$q$], NULL),
 ('B13', 'BR11', 'reject', 'Renew a book other members are waiting for',
   ARRAY[$q$SELECT fn_renew_loan(4)$q$], NULL),
 ('B14', 'BR11', 'reject', 'Renew a third time',
   ARRAY[$q$SELECT fn_renew_loan(2)$q$, $q$SELECT fn_renew_loan(2)$q$, $q$SELECT fn_renew_loan(2)$q$], NULL),
 ('B15', 'BR13', 'reject', 'Return a loan that was already returned',
   ARRAY[$q$SELECT fn_return_loan(17)$q$], NULL),
 ('B16', 'BR13', 'reject', '"Un-return" a finished loan by direct UPDATE',
   ARRAY[$q$UPDATE loans SET returned_on = NULL WHERE loan_id = 17$q$], NULL),
 ('B17', '-',    'reject', 'Check out a title with no copy on the shelf (all 3 DB Concepts out)',
   ARRAY[$q$SELECT fn_checkout(1, 18)$q$], NULL),
 -- ---------- valid ----------
 ('B18', 'BR8',  'accept', 'Leyla borrows Pride and Prejudice: due date = today + 14 (Student)',
   ARRAY[$q$SELECT fn_checkout(1, 1)$q$],
   $q$SELECT due_on = CURRENT_DATE + 14 FROM loans WHERE member_id = 1 AND returned_on IS NULL AND copy_id = 1$q$),
 ('B19', 'BR9',  'accept', 'Return Great Expectations 8 days late: fine 8 x 0.20 = 1.60 created',
   ARRAY[$q$SELECT fn_return_loan(1)$q$],
   $q$SELECT amount = 1.60 AND days_late = 8 FROM fines WHERE loan_id = 1$q$),
 ('B20', 'BR10', 'accept', 'Same return: Nigar''s hold on Great Expectations becomes ready',
   ARRAY[$q$SELECT fn_return_loan(1)$q$],
   $q$SELECT status = 'ready' AND copy_id = 8 AND ready_until = CURRENT_DATE + 3 FROM reservations WHERE reservation_id = 3$q$),
 ('B21', 'BR3',  'accept', 'Tural collects the Frankenstein copy set aside for him; hold fulfilled',
   ARRAY[$q$SELECT fn_checkout(8, 3)$q$],
   $q$SELECT status = 'fulfilled' FROM reservations WHERE reservation_id = 5$q$),
 ('B22', 'BR11', 'accept', 'Leyla renews Moby-Dick: due date + 14 days, renewals = 1',
   ARRAY[$q$SELECT fn_renew_loan(2)$q$],
   $q$SELECT due_on = CURRENT_DATE + 21 AND renewals = 1 FROM loans WHERE loan_id = 2$q$),
 ('B23', 'BR12', 'accept', 'Leyla places a hold on Database System Concepts (all copies out): queue #3',
   ARRAY[$q$INSERT INTO reservations (book_id, member_id) VALUES (18, 1)$q$],
   $q$SELECT count(*) = 3 FROM reservations WHERE book_id = 18 AND status = 'pending'$q$),
 ('B24', '-',    'accept', 'Paying a fine lowers the member''s unpaid total (Javid can borrow again)',
   ARRAY[$q$UPDATE fines SET paid_on = CURRENT_DATE WHERE fine_id = 9$q$],
   $q$SELECT can_borrow FROM v_member_account WHERE member_id = 16$q$)
) AS t(id, rule, expect, description, stmts, chk)
ORDER BY t.id;

-- =====================================================================
-- PART 3 - Transactions
-- =====================================================================

-- ---------------------------------------------------------------------
-- 3a. ROLLBACK: a checkout is visible inside the transaction and is
--     gone after ROLLBACK.
-- ---------------------------------------------------------------------
BEGIN;
    SELECT fn_checkout(1, 1) AS new_loan_id;                 -- Leyla borrows Pride and Prejudice
    SELECT 'inside transaction' AS moment, count(*) AS leyla_open_loans
      FROM loans WHERE member_id = 1 AND returned_on IS NULL; -- 3
ROLLBACK;
SELECT 'after ROLLBACK' AS moment, count(*) AS leyla_open_loans
  FROM loans WHERE member_id = 1 AND returned_on IS NULL;     -- back to 2

-- ---------------------------------------------------------------------
-- 3b. SAVEPOINT: undo only part of a transaction.
--     Nigar (Staff, limit 8) borrows two books; the second step is undone,
--     the first kept until the final ROLLBACK (keeps the script repeatable).
-- ---------------------------------------------------------------------
BEGIN;
    SELECT fn_checkout(3, 4) AS origin_loan_id;               -- The Origin of Species
    SAVEPOINT before_second_book;
    SELECT fn_checkout(3, 7) AS dracula_loan_id;              -- Dracula
    ROLLBACK TO SAVEPOINT before_second_book;                 -- undo Dracula only
    SELECT b.title AS still_borrowed_in_this_tx
      FROM loans l JOIN copies c ON c.copy_id = l.copy_id JOIN books b ON b.book_id = c.book_id
     WHERE l.member_id = 3 AND l.returned_on IS NULL
     ORDER BY b.title;                                        -- A Tale of Two Cities, The Origin of Species
ROLLBACK;

-- ---------------------------------------------------------------------
-- 3c. Atomicity on error: a batch of three checkouts where the third
--     breaks the loan limit. The error aborts the block and PostgreSQL
--     rolls back ALL of it, so none of the three loans exists.
-- ---------------------------------------------------------------------
DO $$
BEGIN
    PERFORM library.fn_checkout(1, 1);    -- ok   (3 of 3)
    PERFORM library.fn_checkout(1, 4);    -- fails: limit reached
    RAISE NOTICE 'not reached';
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'Batch rolled back as a whole. Reason: %', SQLERRM;
END;
$$;
SELECT 'after failed batch' AS moment, count(*) AS leyla_open_loans
  FROM loans WHERE member_id = 1 AND returned_on IS NULL;     -- still 2

-- ---------------------------------------------------------------------
-- 3d. COMMIT: Nigar borrows "The Adventures of Sherlock Holmes" and the
--     loan is committed (permanent). A second committed transaction
--     returns it, so the shelves are as before (history keeps both).
-- ---------------------------------------------------------------------
BEGIN;
    SELECT fn_checkout(3, 11) AS committed_loan_id;
COMMIT;

SELECT loan_id, title, member_name, loaned_on, due_on
  FROM v_active_loans
 WHERE member_id = 3 AND book_id = 11;                        -- visible to every session now

BEGIN;
    SELECT fn_return_loan((SELECT max(l.loan_id)
                             FROM loans l JOIN copies c ON c.copy_id = l.copy_id
                            WHERE l.member_id = 3 AND c.book_id = 11 AND l.returned_on IS NULL)) AS fine_due;
COMMIT;

-- ---------------------------------------------------------------------
-- 3e. Concurrency (try it by hand in two pgAdmin Query Tool tabs):
--   Tab A: BEGIN; SELECT library.fn_checkout(4, 6);   -- Walden, 1 copy
--   Tab B: SELECT library.fn_checkout(9, 6);
--          -> "No copy of "Walden" is on the shelf right now" because
--             the copy row is locked by A (FOR UPDATE SKIP LOCKED).
--   Tab A: ROLLBACK;  -> Tab B can now borrow it.
-- ---------------------------------------------------------------------

-- =====================================================================
-- PART 4 - Data is unchanged by the tests
-- =====================================================================
SELECT (SELECT count(*) FROM loans WHERE returned_on IS NULL)         AS open_loans,      -- 16
       (SELECT count(*) FROM v_overdue_loans)                         AS overdue_loans,   -- 6
       (SELECT count(*) FROM fines WHERE paid_on IS NULL)             AS unpaid_fines,    -- 6
       (SELECT count(*) FROM reservations WHERE status = 'pending')   AS pending_holds,   -- 4
       (SELECT count(*) FROM v_copy_status WHERE state = 'available') AS copies_on_shelf; -- 21
