-- =====================================================================
--  Old Reading Room - Library Management System
--  04_views_routines.sql : views, functions and triggers
--
--  Business rules enforced here (see report section "Business rules"):
--   BR1  A copy can be on at most one open loan               (unique index + trigger)
--   BR2  Only 'active' copies circulate (not repair/lost/withdrawn)
--   BR3  A copy set aside for a hold can only go to that member
--   BR4  Suspended or expired members cannot borrow
--   BR5  A member cannot exceed the loan limit of their membership type
--   BR6  A member with overdue books cannot borrow more
--   BR7  A member whose unpaid fines exceed the type limit cannot borrow
--   BR8  Due date = loan date + loan period of the membership type
--   BR9  Late return creates a fine = days late x daily fine (automatic)
--   BR10 A returned copy goes to the first member in the hold queue
--   BR11 A loan can be renewed at most twice, only if not overdue and
--        nobody is waiting for the book
--   BR12 A hold can only be placed when no copy is on the shelf, and not
--        for a book the member already has
--   BR13 A returned loan cannot be "un-returned" or moved to another copy/member
-- =====================================================================
SET client_encoding = 'UTF8';   -- the scripts are saved as UTF-8 (e.g. "Brontë")
SET search_path TO library, public;

-- Drop in dependency order so the script can be re-run.
DROP VIEW IF EXISTS v_member_account, v_overdue_loans, v_active_loans, v_book_catalog, v_copy_status CASCADE;

-- =====================================================================
-- VIEWS
-- =====================================================================

-- 1) Current state of every physical copy, derived from loans and holds.
CREATE VIEW v_copy_status AS
SELECT c.copy_id,
       c.book_id,
       c.barcode,
       c.shelf_code,
       c.condition,
       c.circulation_status,
       l.loan_id        AS open_loan_id,
       l.member_id      AS borrower_id,
       l.due_on,
       r.reservation_id AS ready_reservation_id,
       r.member_id      AS held_for_member_id,
       r.ready_until,
       CASE
           WHEN c.circulation_status <> 'active' THEN c.circulation_status
           WHEN l.loan_id IS NOT NULL           THEN 'on_loan'
           WHEN r.reservation_id IS NOT NULL    THEN 'on_hold'
           ELSE 'available'
       END AS state
FROM copies c
LEFT JOIN loans        l ON l.copy_id = c.copy_id AND l.returned_on IS NULL
LEFT JOIN reservations r ON r.copy_id = c.copy_id AND r.status = 'ready';

COMMENT ON VIEW v_copy_status IS 'Availability of each copy: available / on_loan / on_hold / repair / lost / withdrawn';

-- 2) One row per title, ready for the catalog screen.
CREATE VIEW v_book_catalog AS
SELECT b.book_id,
       b.isbn,
       b.title,
       COALESCE(ba.authors, 'Unknown author')                         AS authors,
       b.category_id,
       cat.name                                                       AS category,
       p.name                                                         AS publisher,
       b.publication_year,
       b.pages,
       b.language,
       b.summary,
       cs.shelf_code,
       COALESCE(cs.total_copies, 0)                                   AS total_copies,
       COALESCE(cs.available_copies, 0)                               AS available_copies,
       COALESCE(cs.on_loan_copies, 0)                                 AS on_loan_copies,
       COALESCE(cs.on_hold_copies, 0)                                 AS on_hold_copies,
       cs.next_due_on,
       (SELECT count(*) FROM reservations r
         WHERE r.book_id = b.book_id AND r.status = 'pending')::INT    AS pending_holds
FROM books b
JOIN categories cat ON cat.category_id = b.category_id
LEFT JOIN publishers p ON p.publisher_id = b.publisher_id
LEFT JOIN (
        SELECT bka.book_id,
               string_agg(a.full_name, ', ' ORDER BY bka.author_order) AS authors
        FROM book_authors bka
        JOIN authors a ON a.author_id = bka.author_id
        GROUP BY bka.book_id
     ) ba ON ba.book_id = b.book_id
LEFT JOIN (
        SELECT book_id,
               min(shelf_code)                                            AS shelf_code,
               count(*) FILTER (WHERE circulation_status = 'active')::INT AS total_copies,
               count(*) FILTER (WHERE state = 'available')::INT           AS available_copies,
               count(*) FILTER (WHERE state = 'on_loan')::INT             AS on_loan_copies,
               count(*) FILTER (WHERE state = 'on_hold')::INT             AS on_hold_copies,
               min(due_on)                                                AS next_due_on
        FROM v_copy_status
        GROUP BY book_id
     ) cs ON cs.book_id = b.book_id;

COMMENT ON VIEW v_book_catalog IS 'Catalog: each title with its authors and live copy counts';

-- 3) Every book that is out right now, with overdue maths.
CREATE VIEW v_active_loans AS
SELECT l.loan_id,
       l.copy_id,
       c.barcode,
       b.book_id,
       b.title,
       m.member_id,
       m.full_name                                        AS member_name,
       m.email                                            AS member_email,
       m.phone                                            AS member_phone,
       l.loaned_on,
       l.due_on,
       l.renewals,
       (l.due_on - CURRENT_DATE)                          AS days_left,
       GREATEST(CURRENT_DATE - l.due_on, 0)               AS days_overdue,
       (CURRENT_DATE > l.due_on)                          AS is_overdue,
       (GREATEST(CURRENT_DATE - l.due_on, 0) * mt.daily_fine)::NUMERIC(8,2) AS estimated_fine
FROM loans l
JOIN copies c            ON c.copy_id = l.copy_id
JOIN books b             ON b.book_id = c.book_id
JOIN members m           ON m.member_id = l.member_id
JOIN membership_types mt ON mt.membership_type_id = m.membership_type_id
WHERE l.returned_on IS NULL;

COMMENT ON VIEW v_active_loans IS 'Open loans with days left / days overdue and the fine so far';

-- 4) The overdue report (the expected demo: "identify overdue loans").
CREATE VIEW v_overdue_loans AS
SELECT loan_id, title, barcode, member_id, member_name, member_email, member_phone,
       loaned_on, due_on, days_overdue, estimated_fine
FROM v_active_loans
WHERE is_overdue;

COMMENT ON VIEW v_overdue_loans IS 'Loans past their due date, most urgent first when ordered by days_overdue';

-- =====================================================================
-- FUNCTIONS
-- =====================================================================

-- Why can't this member borrow?  NULL = they can.  Used by the loan
-- trigger (to block) and by v_member_account (to explain on screen).
CREATE OR REPLACE FUNCTION fn_member_block_reason(p_member_id INT)
RETURNS TEXT
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_m        RECORD;
    v_active   INT;
    v_overdue  INT;
    v_unpaid   NUMERIC(10,2);
BEGIN
    SELECT m.status, m.membership_expires_on, mt.max_active_loans, mt.max_unpaid_fines
      INTO v_m
      FROM members m
      JOIN membership_types mt ON mt.membership_type_id = m.membership_type_id
     WHERE m.member_id = p_member_id;

    IF NOT FOUND THEN
        RETURN 'Member ' || p_member_id || ' does not exist.';
    END IF;
    IF v_m.status = 'suspended' THEN                                           -- BR4
        RETURN 'This library card is suspended. Please speak to a librarian.';
    END IF;
    IF v_m.membership_expires_on < CURRENT_DATE THEN                           -- BR4
        RETURN 'This library card expired on ' || to_char(v_m.membership_expires_on, 'DD Mon YYYY') || '.';
    END IF;

    SELECT count(*), count(*) FILTER (WHERE due_on < CURRENT_DATE)
      INTO v_active, v_overdue
      FROM loans
     WHERE member_id = p_member_id AND returned_on IS NULL;

    IF v_overdue > 0 THEN                                                      -- BR6
        RETURN 'There ' || CASE WHEN v_overdue = 1 THEN 'is 1 overdue book' ELSE 'are ' || v_overdue || ' overdue books' END
               || ' on this card. Please return ' || CASE WHEN v_overdue = 1 THEN 'it' ELSE 'them' END || ' first.';
    END IF;
    IF v_active >= v_m.max_active_loans THEN                                   -- BR5
        RETURN 'The loan limit of ' || v_m.max_active_loans || ' books has been reached.';
    END IF;

    SELECT COALESCE(sum(f.amount), 0)
      INTO v_unpaid
      FROM fines f
      JOIN loans l ON l.loan_id = f.loan_id
     WHERE l.member_id = p_member_id AND f.paid_on IS NULL;

    IF v_unpaid > v_m.max_unpaid_fines THEN                                    -- BR7
        RETURN 'Unpaid fines of ' || to_char(v_unpaid, 'FM990.00') || ' AZN are over the '
               || to_char(v_m.max_unpaid_fines, 'FM990.00') || ' AZN limit.';
    END IF;

    RETURN NULL;
END;
$$;

-- 5) Member account summary (uses the function above).
CREATE VIEW v_member_account AS
SELECT m.member_id,
       m.full_name,
       m.email,
       m.phone,
       m.role,
       m.status,
       m.joined_on,
       m.membership_expires_on,
       mt.membership_type_id,
       mt.name                                  AS membership_type,
       mt.max_active_loans,
       mt.loan_period_days,
       mt.daily_fine,
       COALESCE(lo.active_loans, 0)             AS active_loans,
       COALESCE(lo.overdue_loans, 0)            AS overdue_loans,
       COALESCE(fi.unpaid_fines, 0)::NUMERIC(10,2) AS unpaid_fines,
       COALESCE(rs.active_holds, 0)             AS active_holds,
       fn_member_block_reason(m.member_id)      AS block_reason,
       (fn_member_block_reason(m.member_id) IS NULL) AS can_borrow
FROM members m
JOIN membership_types mt ON mt.membership_type_id = m.membership_type_id
LEFT JOIN (SELECT member_id,
                  count(*)::INT                                        AS active_loans,
                  count(*) FILTER (WHERE due_on < CURRENT_DATE)::INT   AS overdue_loans
             FROM loans WHERE returned_on IS NULL GROUP BY member_id) lo ON lo.member_id = m.member_id
LEFT JOIN (SELECT l.member_id, sum(f.amount) AS unpaid_fines
             FROM fines f JOIN loans l ON l.loan_id = f.loan_id
            WHERE f.paid_on IS NULL GROUP BY l.member_id) fi ON fi.member_id = m.member_id
LEFT JOIN (SELECT member_id, count(*)::INT AS active_holds
             FROM reservations WHERE status IN ('pending', 'ready') GROUP BY member_id) rs ON rs.member_id = m.member_id;

COMMENT ON VIEW v_member_account IS 'Per-member totals and whether they may borrow (with the reason if not)';

-- ---------------------------------------------------------------------
-- Give a freed copy to the first member waiting for that title (BR10).
-- Returns the reservation id that became ready, or NULL.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_promote_next_reservation(p_copy_id INT, p_from DATE DEFAULT CURRENT_DATE)
RETURNS INT
LANGUAGE plpgsql
AS $$
DECLARE
    v_book INT;
    v_res  INT;
BEGIN
    SELECT book_id INTO v_book FROM copies
     WHERE copy_id = p_copy_id AND circulation_status = 'active';
    IF NOT FOUND THEN
        RETURN NULL;
    END IF;

    SELECT reservation_id INTO v_res
      FROM reservations
     WHERE book_id = v_book AND status = 'pending'
     ORDER BY reserved_at
     LIMIT 1
     FOR UPDATE SKIP LOCKED;

    IF v_res IS NOT NULL THEN
        UPDATE reservations
           SET status = 'ready', copy_id = p_copy_id, ready_until = p_from + 3
         WHERE reservation_id = v_res;
    END IF;
    RETURN v_res;
END;
$$;

-- ---------------------------------------------------------------------
-- Holds that were not picked up in time expire; the copy moves on.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_expire_reservations()
RETURNS INT
LANGUAGE plpgsql
AS $$
DECLARE
    v_row   RECORD;
    v_count INT := 0;
BEGIN
    FOR v_row IN
        UPDATE reservations
           SET status = 'expired'
         WHERE status = 'ready' AND ready_until < CURRENT_DATE
        RETURNING copy_id
    LOOP
        PERFORM fn_promote_next_reservation(v_row.copy_id);
        v_count := v_count + 1;
    END LOOP;
    RETURN v_count;
END;
$$;

-- =====================================================================
-- TRIGGERS
-- =====================================================================

-- members: normalise e-mail and name before the CHECK constraints run.
CREATE OR REPLACE FUNCTION trg_members_normalize()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    NEW.email     := lower(btrim(NEW.email));
    NEW.full_name := regexp_replace(btrim(NEW.full_name), '\s+', ' ', 'g');
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS members_normalize ON members;
CREATE TRIGGER members_normalize
BEFORE INSERT OR UPDATE OF email, full_name ON members
FOR EACH ROW EXECUTE FUNCTION trg_members_normalize();

-- loans BEFORE INSERT: every lending rule in one place (BR1-BR8).
CREATE OR REPLACE FUNCTION trg_loans_before_insert()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_copy    RECORD;
    v_reason  TEXT;
    v_period  SMALLINT;
    v_held    INT;
BEGIN
    -- Historical rows (already returned) are records of the past, not new lending.
    IF NEW.returned_on IS NOT NULL THEN
        RETURN NEW;
    END IF;

    -- Lock the member row: two simultaneous checkouts for the same member
    -- are serialised, so the loan limit cannot be exceeded by a race.
    PERFORM 1 FROM members WHERE member_id = NEW.member_id FOR UPDATE;

    SELECT c.copy_id, c.circulation_status, b.title
      INTO v_copy
      FROM copies c JOIN books b ON b.book_id = c.book_id
     WHERE c.copy_id = NEW.copy_id
       FOR UPDATE OF c;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Copy % does not exist.', NEW.copy_id
              USING ERRCODE = 'foreign_key_violation';
    END IF;

    IF v_copy.circulation_status <> 'active' THEN                              -- BR2
        RAISE EXCEPTION 'This copy of "%" cannot be lent: it is marked as %.', v_copy.title, v_copy.circulation_status
              USING HINT = 'Only copies with circulation_status = active circulate.';
    END IF;

    IF EXISTS (SELECT 1 FROM loans WHERE copy_id = NEW.copy_id AND returned_on IS NULL) THEN   -- BR1
        RAISE EXCEPTION 'This copy of "%" is already out on loan.', v_copy.title;
    END IF;

    SELECT member_id INTO v_held
      FROM reservations WHERE copy_id = NEW.copy_id AND status = 'ready';
    IF FOUND AND v_held <> NEW.member_id THEN                                  -- BR3
        RAISE EXCEPTION 'This copy of "%" is set aside for another member''s hold.', v_copy.title;
    END IF;

    v_reason := fn_member_block_reason(NEW.member_id);                         -- BR4-BR7
    IF v_reason IS NOT NULL THEN
        RAISE EXCEPTION '%', v_reason USING HINT = 'Borrowing is blocked for member ' || NEW.member_id || '.';
    END IF;

    SELECT mt.loan_period_days INTO v_period                                   -- BR8
      FROM members m JOIN membership_types mt ON mt.membership_type_id = m.membership_type_id
     WHERE m.member_id = NEW.member_id;

    NEW.loaned_on := COALESCE(NEW.loaned_on, CURRENT_DATE);
    NEW.due_on    := COALESCE(NEW.due_on, NEW.loaned_on + v_period);
    NEW.renewals  := 0;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS loans_before_insert ON loans;
CREATE TRIGGER loans_before_insert
BEFORE INSERT ON loans
FOR EACH ROW EXECUTE FUNCTION trg_loans_before_insert();

-- loans AFTER INSERT: borrowing a title fulfils the member's hold on it.
CREATE OR REPLACE FUNCTION trg_loans_after_insert()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.returned_on IS NULL THEN
        UPDATE reservations r
           SET status = 'fulfilled', copy_id = NEW.copy_id
          FROM copies c
         WHERE c.copy_id = NEW.copy_id
           AND r.book_id = c.book_id
           AND r.member_id = NEW.member_id
           AND r.status IN ('pending', 'ready');
    END IF;
    RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS loans_after_insert ON loans;
CREATE TRIGGER loans_after_insert
AFTER INSERT ON loans
FOR EACH ROW EXECUTE FUNCTION trg_loans_after_insert();

-- loans BEFORE UPDATE: a loan's identity and a finished return are final (BR13).
CREATE OR REPLACE FUNCTION trg_loans_before_update()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.copy_id <> OLD.copy_id OR NEW.member_id <> OLD.member_id THEN
        RAISE EXCEPTION 'Loan %: the copy and the member of a loan cannot be changed.', OLD.loan_id;
    END IF;
    IF OLD.returned_on IS NOT NULL AND NEW.returned_on IS DISTINCT FROM OLD.returned_on THEN
        RAISE EXCEPTION 'Loan % was already returned on %.', OLD.loan_id, to_char(OLD.returned_on, 'DD Mon YYYY');
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS loans_before_update ON loans;
CREATE TRIGGER loans_before_update
BEFORE UPDATE ON loans
FOR EACH ROW EXECUTE FUNCTION trg_loans_before_update();

-- loans AFTER UPDATE OF returned_on: fine for lateness + next hold (BR9, BR10).
CREATE OR REPLACE FUNCTION trg_loans_after_return()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_days INT;
    v_rate NUMERIC(6,2);
BEGIN
    v_days := NEW.returned_on - NEW.due_on;
    IF v_days > 0 THEN
        SELECT mt.daily_fine INTO v_rate
          FROM members m JOIN membership_types mt ON mt.membership_type_id = m.membership_type_id
         WHERE m.member_id = NEW.member_id;
        IF v_rate > 0 THEN
            INSERT INTO fines (loan_id, reason, days_late, amount, issued_on)
            VALUES (NEW.loan_id, 'overdue', v_days, v_days * v_rate, NEW.returned_on);
        END IF;
    END IF;

    PERFORM fn_promote_next_reservation(NEW.copy_id, NEW.returned_on);
    RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS loans_after_return ON loans;
CREATE TRIGGER loans_after_return
AFTER UPDATE OF returned_on ON loans
FOR EACH ROW
WHEN (OLD.returned_on IS NULL AND NEW.returned_on IS NOT NULL)
EXECUTE FUNCTION trg_loans_after_return();

-- reservations BEFORE INSERT: when may a hold be placed? (BR12)
CREATE OR REPLACE FUNCTION trg_reservations_before_insert()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_title TEXT;
    v_m     RECORD;
BEGIN
    IF NEW.status <> 'pending' THEN
        RETURN NEW;           -- historical rows
    END IF;

    SELECT title INTO v_title FROM books WHERE book_id = NEW.book_id;
    SELECT status, membership_expires_on INTO v_m FROM members WHERE member_id = NEW.member_id;

    IF v_m.status = 'suspended' OR v_m.membership_expires_on < CURRENT_DATE THEN
        RAISE EXCEPTION 'This library card cannot place holds (suspended or expired).';
    END IF;

    IF EXISTS (SELECT 1 FROM reservations
                WHERE member_id = NEW.member_id AND book_id = NEW.book_id AND status IN ('pending', 'ready')) THEN
        RAISE EXCEPTION 'You already have a hold on "%".', v_title
              USING ERRCODE = 'unique_violation';
    END IF;

    IF EXISTS (SELECT 1 FROM loans l JOIN copies c ON c.copy_id = l.copy_id
                WHERE l.member_id = NEW.member_id AND c.book_id = NEW.book_id AND l.returned_on IS NULL) THEN
        RAISE EXCEPTION 'You already have "%" on loan.', v_title;
    END IF;

    IF EXISTS (SELECT 1 FROM v_copy_status WHERE book_id = NEW.book_id AND state = 'available') THEN
        RAISE EXCEPTION 'A copy of "%" is on the shelf, so it can be borrowed straight away.', v_title
              USING HINT = 'Holds are only for books with no copy available.';
    END IF;

    NEW.reserved_at := COALESCE(NEW.reserved_at, now());
    NEW.copy_id     := NULL;
    NEW.ready_until := NULL;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS reservations_before_insert ON reservations;
CREATE TRIGGER reservations_before_insert
BEFORE INSERT ON reservations
FOR EACH ROW EXECUTE FUNCTION trg_reservations_before_insert();

-- =====================================================================
-- WORKFLOW FUNCTIONS (called by the Java backend)
-- =====================================================================

-- Check out: pick the right copy of a title and create the loan.
-- Returns the new loan_id. All rule checks happen in the loan trigger.
CREATE OR REPLACE FUNCTION fn_checkout(p_member_id INT, p_book_id INT)
RETURNS INT
LANGUAGE plpgsql
AS $$
DECLARE
    v_copy  INT;
    v_loan  INT;
    v_title TEXT;
BEGIN
    SELECT title INTO v_title FROM books WHERE book_id = p_book_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Book % does not exist.', p_book_id USING ERRCODE = 'foreign_key_violation';
    END IF;

    PERFORM fn_expire_reservations();

    -- 1st choice: a copy already set aside for this member's hold.
    SELECT copy_id INTO v_copy
      FROM reservations
     WHERE member_id = p_member_id AND book_id = p_book_id AND status = 'ready';

    -- Otherwise: any copy that is on the shelf (lowest copy id first).
    IF v_copy IS NULL THEN
        SELECT c.copy_id INTO v_copy
          FROM copies c
         WHERE c.book_id = p_book_id
           AND c.circulation_status = 'active'
           AND NOT EXISTS (SELECT 1 FROM loans l WHERE l.copy_id = c.copy_id AND l.returned_on IS NULL)
           AND NOT EXISTS (SELECT 1 FROM reservations r WHERE r.copy_id = c.copy_id AND r.status = 'ready')
         ORDER BY c.copy_id
         LIMIT 1
           FOR UPDATE OF c SKIP LOCKED;
    END IF;

    IF v_copy IS NULL THEN
        RAISE EXCEPTION 'No copy of "%" is on the shelf right now. You can place a hold instead.', v_title;
    END IF;

    INSERT INTO loans (copy_id, member_id) VALUES (v_copy, p_member_id)
    RETURNING loan_id INTO v_loan;
    RETURN v_loan;
END;
$$;

-- Return: close the loan. Returns the fine created (0 if on time).
CREATE OR REPLACE FUNCTION fn_return_loan(p_loan_id INT, p_returned_on DATE DEFAULT CURRENT_DATE)
RETURNS NUMERIC
LANGUAGE plpgsql
AS $$
DECLARE
    v_returned DATE;
    v_fine     NUMERIC(8,2);
BEGIN
    SELECT returned_on INTO v_returned FROM loans WHERE loan_id = p_loan_id FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Loan % does not exist.', p_loan_id;
    END IF;
    IF v_returned IS NOT NULL THEN
        RAISE EXCEPTION 'This book was already returned on %.', to_char(v_returned, 'DD Mon YYYY');
    END IF;

    UPDATE loans SET returned_on = p_returned_on WHERE loan_id = p_loan_id;

    SELECT amount INTO v_fine FROM fines WHERE loan_id = p_loan_id AND reason = 'overdue';
    RETURN COALESCE(v_fine, 0);
END;
$$;

-- Renew: push the due date back by one loan period (BR11). Returns new due date.
CREATE OR REPLACE FUNCTION fn_renew_loan(p_loan_id INT)
RETURNS DATE
LANGUAGE plpgsql
AS $$
DECLARE
    v_l      RECORD;
    v_new    DATE;
BEGIN
    SELECT l.loan_id, l.due_on, l.renewals, l.returned_on, c.book_id, b.title, mt.loan_period_days
      INTO v_l
      FROM loans l
      JOIN copies c            ON c.copy_id = l.copy_id
      JOIN books b             ON b.book_id = c.book_id
      JOIN members m           ON m.member_id = l.member_id
      JOIN membership_types mt ON mt.membership_type_id = m.membership_type_id
     WHERE l.loan_id = p_loan_id
       FOR UPDATE OF l;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Loan % does not exist.', p_loan_id;
    END IF;
    IF v_l.returned_on IS NOT NULL THEN
        RAISE EXCEPTION 'This book has already been returned.';
    END IF;
    IF v_l.due_on < CURRENT_DATE THEN
        RAISE EXCEPTION 'Overdue books cannot be renewed. Please return "%".', v_l.title;
    END IF;
    IF v_l.renewals >= 2 THEN
        RAISE EXCEPTION '"%" has already been renewed twice.', v_l.title;
    END IF;
    IF EXISTS (SELECT 1 FROM reservations WHERE book_id = v_l.book_id AND status = 'pending') THEN
        RAISE EXCEPTION 'Someone is waiting for "%", so it cannot be renewed.', v_l.title;
    END IF;

    v_new := v_l.due_on + v_l.loan_period_days;
    UPDATE loans SET due_on = v_new, renewals = renewals + 1 WHERE loan_id = p_loan_id;
    RETURN v_new;
END;
$$;
