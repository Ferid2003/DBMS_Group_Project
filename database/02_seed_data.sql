-- =====================================================================
--  Old Reading Room - Library Management System
--  02_seed_data.sql : reproducible sample data
--
--  * All dates are relative to CURRENT_DATE, so whenever the script is
--    run there are loans that are on time, due soon and overdue.
--  * Every demo account uses the password:  library123
--      member    : leyla.aliyeva@example.com
--      librarian : librarian@example.com
--  * Re-runnable: tables are truncated and identities restarted first.
-- =====================================================================
SET client_encoding = 'UTF8';   -- the scripts are saved as UTF-8 (e.g. "Brontë")
SET search_path TO library, public;

BEGIN;

TRUNCATE fines, reservations, loans, copies, book_authors, books,
         authors, categories, publishers, members, membership_types
         RESTART IDENTITY CASCADE;

-- ---------------------------------------------------------------------
-- Membership types (lending policies)
-- ---------------------------------------------------------------------
INSERT INTO membership_types (membership_type_id, name, max_active_loans, loan_period_days, daily_fine, max_unpaid_fines) VALUES
 (1, 'Student', 3, 14, 0.20,  5.00),
 (2, 'Staff',   8, 28, 0.10, 10.00),
 (3, 'Public',  2, 14, 0.50,  5.00);

-- ---------------------------------------------------------------------
-- Members (16 members + 2 librarians). Password hashes are BCrypt,
-- produced by pgcrypto so the Java backend can verify them.
-- ---------------------------------------------------------------------
INSERT INTO members (member_id, full_name, email, password_hash, phone, role, membership_type_id, status, joined_on, membership_expires_on) VALUES
 ( 1, 'Leyla Aliyeva',      'leyla.aliyeva@example.com',      crypt('library123', gen_salt('bf', 10)), '+994 50 111 22 01', 'member',    1, 'active',    CURRENT_DATE - 300, CURRENT_DATE + 65),
 ( 2, 'Murad Hasanov',      'murad.hasanov@example.com',      crypt('library123', gen_salt('bf', 10)), '+994 50 111 22 02', 'member',    1, 'active',    CURRENT_DATE - 280, CURRENT_DATE + 85),
 ( 3, 'Nigar Safarova',     'nigar.safarova@example.com',     crypt('library123', gen_salt('bf', 10)), '+994 55 111 22 03', 'member',    2, 'active',    CURRENT_DATE - 700, CURRENT_DATE + 30),
 ( 4, 'Elvin Mammadov',     'elvin.mammadov@example.com',     crypt('library123', gen_salt('bf', 10)), '+994 50 111 22 04', 'member',    1, 'active',    CURRENT_DATE - 200, CURRENT_DATE + 165),
 ( 5, 'Aysel Guliyeva',     'aysel.guliyeva@example.com',     crypt('library123', gen_salt('bf', 10)), '+994 70 111 22 05', 'member',    3, 'active',    CURRENT_DATE - 150, CURRENT_DATE + 215),
 ( 6, 'Rashad Ismayilov',   'rashad.ismayilov@example.com',   crypt('library123', gen_salt('bf', 10)), '+994 55 111 22 06', 'member',    2, 'active',    CURRENT_DATE - 900, CURRENT_DATE + 200),
 ( 7, 'Gunel Huseynova',    'gunel.huseynova@example.com',    crypt('library123', gen_salt('bf', 10)), '+994 50 111 22 07', 'member',    1, 'active',    CURRENT_DATE - 120, CURRENT_DATE + 245),
 ( 8, 'Tural Abbasov',      'tural.abbasov@example.com',      crypt('library123', gen_salt('bf', 10)), NULL,                'member',    1, 'active',    CURRENT_DATE - 100, CURRENT_DATE + 265),
 ( 9, 'Sabina Karimova',    'sabina.karimova@example.com',    crypt('library123', gen_salt('bf', 10)), '+994 77 111 22 09', 'member',    3, 'active',    CURRENT_DATE -  90, CURRENT_DATE + 275),
 (10, 'Kamran Rzayev',      'kamran.rzayev@example.com',      crypt('library123', gen_salt('bf', 10)), '+994 50 111 22 10', 'member',    1, 'active',    CURRENT_DATE -  80, CURRENT_DATE + 285),
 (11, 'Lala Jafarova',      'lala.jafarova@example.com',      crypt('library123', gen_salt('bf', 10)), '+994 55 111 22 11', 'member',    2, 'active',    CURRENT_DATE - 500, CURRENT_DATE + 230),
 (12, 'Orkhan Babayev',     'orkhan.babayev@example.com',     crypt('library123', gen_salt('bf', 10)), '+994 50 111 22 12', 'member',    1, 'suspended', CURRENT_DATE - 260, CURRENT_DATE + 105),
 (13, 'Narmin Hajiyeva',    'narmin.hajiyeva@example.com',    crypt('library123', gen_salt('bf', 10)), '+994 70 111 22 13', 'member',    1, 'active',    CURRENT_DATE -  60, CURRENT_DATE + 305),
 (14, 'Farid Agayev',       'farid.agayev@example.com',       crypt('library123', gen_salt('bf', 10)), '+994 50 111 22 14', 'member',    3, 'active',    CURRENT_DATE - 400, CURRENT_DATE -  35),
 (15, 'Samira Mustafayeva', 'samira.mustafayeva@example.com', crypt('library123', gen_salt('bf', 10)), '+994 55 111 22 15', 'member',    2, 'active',    CURRENT_DATE - 330, CURRENT_DATE + 400),
 (16, 'Javid Guliyev',      'javid.guliyev@example.com',      crypt('library123', gen_salt('bf', 10)), '+994 50 111 22 16', 'member',    1, 'active',    CURRENT_DATE -  70, CURRENT_DATE + 295),
 (17, 'Zarina Bagirova',    'librarian@example.com',          crypt('library123', gen_salt('bf', 10)), '+994 12 444 00 17', 'librarian', 2, 'active',    CURRENT_DATE - 1200, CURRENT_DATE + 600),
 (18, 'Ilkin Nasirov',      'ilkin.nasirov@example.com',      crypt('library123', gen_salt('bf', 10)), '+994 12 444 00 18', 'librarian', 2, 'active',    CURRENT_DATE - 800, CURRENT_DATE + 600);

-- ---------------------------------------------------------------------
-- Publishers, categories, authors
-- ---------------------------------------------------------------------
INSERT INTO publishers (publisher_id, name, city, country) VALUES
 ( 1, 'Penguin Classics',       'London',            'United Kingdom'),
 ( 2, 'Dover Publications',     'Mineola',           'United States'),
 ( 3, 'Oxford University Press','Oxford',            'United Kingdom'),
 ( 4, 'Bantam Books',           'New York',          'United States'),
 ( 5, 'Houghton Mifflin',       'Boston',            'United States'),
 ( 6, 'Prentice Hall',          'Englewood Cliffs',  'United States'),
 ( 7, 'McGraw-Hill Education',  'New York',          'United States'),
 ( 8, 'MIT Press',              'Cambridge',         'United States'),
 ( 9, 'W. W. Norton',           'New York',          'United States'),
 (10, 'HarperCollins',          'New York',          'United States'),
 (11, 'Signet Classics',        'New York',          'United States'),
 (12, 'Azerneshr',              'Baku',              'Azerbaijan');        -- no books yet (outer-join example)

INSERT INTO categories (category_id, name, description) VALUES
 (1, 'Fiction',    'Novels and short stories'),
 (2, 'Science',    'Natural and physical sciences'),
 (3, 'Nature',     'Ecology, environment and the outdoors'),
 (4, 'History',    'World and regional history'),
 (5, 'Philosophy', 'Classical and modern philosophy'),
 (6, 'Computing',  'Computer science and programming'),
 (7, 'Poetry',     'Poems and verse - shelf being prepared');  -- no books yet (outer-join example)

INSERT INTO authors (author_id, full_name, birth_year, nationality) VALUES
 ( 1, 'Jane Austen',          1775, 'British'),
 ( 2, 'Herman Melville',      1819, 'American'),
 ( 3, 'Mary Shelley',         1797, 'British'),
 ( 4, 'Charles Darwin',       1809, 'British'),
 ( 5, 'Charles Dickens',      1812, 'British'),
 ( 6, 'Henry David Thoreau',  1817, 'American'),
 ( 7, 'Bram Stoker',          1847, 'Irish'),
 ( 8, 'Charlotte Brontë',     1816, 'British'),
 ( 9, 'Emily Brontë',         1818, 'British'),
 (10, 'Arthur Conan Doyle',   1859, 'British'),
 (11, 'Leo Tolstoy',          1828, 'Russian'),
 (12, 'Fyodor Dostoevsky',    1821, 'Russian'),
 (13, 'Plato',                -428, 'Greek'),
 (14, 'Stephen Hawking',      1942, 'British'),
 (15, 'Rachel Carson',        1907, 'American'),
 (16, 'Brian W. Kernighan',   1942, 'Canadian'),
 (17, 'Dennis M. Ritchie',    1941, 'American'),
 (18, 'Abraham Silberschatz', NULL, NULL),
 (19, 'Henry F. Korth',       NULL, NULL),
 (20, 'S. Sudarshan',         NULL, NULL),
 (21, 'Harold Abelson',       1947, 'American'),
 (22, 'Gerald Jay Sussman',   1947, 'American'),
 (23, 'Terry Pratchett',      1948, 'British'),
 (24, 'Neil Gaiman',          1960, 'British'),
 (25, 'Kurban Said',          NULL, NULL),
 (26, 'Jared Diamond',        1937, 'American'),
 (27, 'Marcus Aurelius',       121, 'Roman'),
 (28, 'Herodotus',            -484, 'Greek');

-- ---------------------------------------------------------------------
-- Books (25 titles) and their authors
-- ---------------------------------------------------------------------
INSERT INTO books (book_id, isbn, title, publication_year, category_id, publisher_id, language, pages, summary, added_on) VALUES
 ( 1, '9780141439518', 'Pride and Prejudice',                 1813, 1,  1, 'English', 480,  'Elizabeth Bennet and Mr Darcy misjudge each other in Regency England.', CURRENT_DATE - 900),
 ( 2, '9780142437247', 'Moby-Dick',                           1851, 1,  1, 'English', 720,  'Captain Ahab hunts the white whale that took his leg.',                CURRENT_DATE - 900),
 ( 3, '9780486282114', 'Frankenstein',                        1818, 1,  2, 'English', 166,  'A young scientist creates a living being and abandons it.',            CURRENT_DATE - 850),
 ( 4, '9780451529060', 'The Origin of Species',               1859, 2, 11, 'English', 512,  'Darwin sets out the theory of evolution by natural selection.',        CURRENT_DATE - 850),
 ( 5, '9780141439563', 'Great Expectations',                  1861, 1,  1, 'English', 544,  'The orphan Pip rises in society thanks to a secret benefactor.',       CURRENT_DATE - 800),
 ( 6, '9780620451710', 'Walden',                              1854, 3,  2, 'English', 224,  'Two years of simple living in a cabin by Walden Pond.',                CURRENT_DATE - 800),
 ( 7, '9780486411095', 'Dracula',                             1897, 1,  2, 'English', 400,  'Letters and diaries tell of a Transylvanian count who comes to London.', CURRENT_DATE - 760),
 ( 8, '9780141439600', 'A Tale of Two Cities',                1859, 1,  1, 'English', 489,  'London and Paris before and during the French Revolution.',           CURRENT_DATE - 760),
 ( 9, '9780141441146', 'Jane Eyre',                           1847, 1,  1, 'English', 624,  'An orphaned governess finds love and independence.',                  CURRENT_DATE - 700),
 (10, '9780141439556', 'Wuthering Heights',                   1847, 1,  1, 'English', 416,  'A fierce love story on the Yorkshire moors.',                         CURRENT_DATE - 700),
 (11, '9780199536023', 'The Adventures of Sherlock Holmes',   1892, 1,  3, 'English', 368,  'Twelve cases of the great consulting detective.',                     CURRENT_DATE - 650),
 (12, '9780140447934', 'War and Peace',                       1869, 1,  1, 'English', 1440, 'Russian families live through the Napoleonic wars.',                  CURRENT_DATE - 650),
 (13, '9780140449136', 'Crime and Punishment',                1866, 1,  1, 'English', 720,  'A poor student commits a murder and wrestles with his conscience.',   CURRENT_DATE - 600),
 (14, '9780140449143', 'The Republic',                        -375, 5,  1, 'English', 416,  'Socrates and friends ask what justice is and what the ideal city is.', CURRENT_DATE - 600),
 (15, '9780553380163', 'A Brief History of Time',             1988, 2,  4, 'English', 212,  'From the Big Bang to black holes, for the general reader.',            CURRENT_DATE - 500),
 (16, '9780618249060', 'Silent Spring',                       1962, 3,  5, 'English', 378,  'How pesticides harm birds, wildlife and people.',                      CURRENT_DATE - 500),
 (17, '9780131103627', 'The C Programming Language',          1978, 6,  6, 'English', 272,  'The classic introduction to C by its creators.',                      CURRENT_DATE - 400),
 (18, '9780078022159', 'Database System Concepts',            2019, 6,  7, 'English', 1376, 'Relational model, SQL, design, storage, indexing and transactions.',   CURRENT_DATE - 400),
 (19, '9780262510875', 'Structure and Interpretation of Computer Programs', 1985, 6, 8, 'English', 657, 'Programming as the art of building abstractions.',         CURRENT_DATE - 350),
 (20, '9780060853983', 'Good Omens',                          1990, 1, 10, 'English', 432,  'An angel and a demon try to stop the end of the world.',              CURRENT_DATE - 300),
 (21, '9780140184914', 'Ali and Nino',                        1937, 1,  1, 'English', 288,  'A love story between a Muslim boy and a Christian girl in Baku.',     CURRENT_DATE - 300),
 (22, '9780393354324', 'Guns, Germs, and Steel',              1997, 4,  9, 'English', 528,  'Why some societies came to dominate others.',                         CURRENT_DATE - 200),
 (23, '9780141439747', 'Oliver Twist',                        1838, 1,  1, 'English', 608,  'An orphan falls in with a gang of pickpockets in London.',            CURRENT_DATE - 200),
 (24, '9780140449334', 'Meditations',                          180, 5,  1, 'English', 304,  'Private notes on Stoic philosophy by a Roman emperor.',                CURRENT_DATE -  20),
 (25, '9780140449082', 'The Histories',                        -430, 4,  1, 'English', 784,  'The Greek-Persian wars and the peoples of the ancient world.',         CURRENT_DATE -  20);

INSERT INTO book_authors (book_id, author_id, author_order) VALUES
 ( 1,  1, 1), ( 2,  2, 1), ( 3,  3, 1), ( 4,  4, 1), ( 5,  5, 1),
 ( 6,  6, 1), ( 7,  7, 1), ( 8,  5, 1), ( 9,  8, 1), (10,  9, 1),
 (11, 10, 1), (12, 11, 1), (13, 12, 1), (14, 13, 1), (15, 14, 1),
 (16, 15, 1),
 (17, 16, 1), (17, 17, 2),                 -- Kernighan & Ritchie
 (18, 18, 1), (18, 19, 2), (18, 20, 3),    -- Silberschatz, Korth & Sudarshan
 (19, 21, 1), (19, 22, 2),                 -- Abelson & Sussman
 (20, 23, 1), (20, 24, 2),                 -- Pratchett & Gaiman
 (21, 25, 1), (22, 26, 1), (23,  5, 1),
 (24, 27, 1), (25, 28, 1);

-- ---------------------------------------------------------------------
-- Copies (40 physical items)
-- ---------------------------------------------------------------------
INSERT INTO copies (copy_id, book_id, barcode, shelf_code, acquired_on, price, condition, circulation_status) VALUES
 ( 1,  1, 'LIB-000001', 'F-12', CURRENT_DATE - 900, 12.50, 'good',    'active'),
 ( 2,  1, 'LIB-000002', 'F-12', CURRENT_DATE - 600, 12.50, 'good',    'active'),
 ( 3,  2, 'LIB-000003', 'F-31', CURRENT_DATE - 900, 18.00, 'worn',    'active'),
 ( 4,  2, 'LIB-000004', 'F-31', CURRENT_DATE - 400, 18.00, 'good',    'active'),
 ( 5,  3, 'LIB-000005', 'F-27', CURRENT_DATE - 850,  8.00, 'good',    'active'),
 ( 6,  4, 'LIB-000006', 'S-04', CURRENT_DATE - 850, 14.00, 'good',    'active'),
 ( 7,  4, 'LIB-000007', 'S-04', CURRENT_DATE - 300, 14.00, 'new',     'active'),
 ( 8,  5, 'LIB-000008', 'F-09', CURRENT_DATE - 800, 11.00, 'good',    'active'),
 ( 9,  6, 'LIB-000009', 'N-02', CURRENT_DATE - 800,  7.50, 'worn',    'active'),
 (10,  7, 'LIB-000010', 'F-15', CURRENT_DATE - 760,  9.00, 'good',    'active'),
 (11,  7, 'LIB-000011', 'F-15', CURRENT_DATE - 500,  9.00, 'good',    'active'),
 (12,  8, 'LIB-000012', 'F-10', CURRENT_DATE - 760, 10.00, 'good',    'active'),
 (13,  9, 'LIB-000013', 'F-14', CURRENT_DATE - 700, 11.50, 'good',    'active'),
 (14,  9, 'LIB-000014', 'F-14', CURRENT_DATE - 300, 11.50, 'new',     'active'),
 (15, 10, 'LIB-000015', 'F-16', CURRENT_DATE - 700, 10.50, 'good',    'active'),
 (16, 11, 'LIB-000016', 'F-21', CURRENT_DATE - 650, 13.00, 'good',    'active'),
 (17, 11, 'LIB-000017', 'F-21', CURRENT_DATE - 650, 13.00, 'good',    'active'),
 (18, 11, 'LIB-000018', 'F-21', CURRENT_DATE - 200, 13.00, 'new',     'active'),
 (19, 12, 'LIB-000019', 'F-33', CURRENT_DATE - 650, 22.00, 'good',    'active'),
 (20, 13, 'LIB-000020', 'F-34', CURRENT_DATE - 600, 15.00, 'good',    'active'),
 (21, 13, 'LIB-000021', 'F-34', CURRENT_DATE - 300, 15.00, 'good',    'active'),
 (22, 14, 'LIB-000022', 'P-01', CURRENT_DATE - 600, 12.00, 'good',    'active'),
 (23, 15, 'LIB-000023', 'S-07', CURRENT_DATE - 500, 16.00, 'good',    'active'),
 (24, 15, 'LIB-000024', 'S-07', CURRENT_DATE - 500, 16.00, 'good',    'active'),
 (25, 16, 'LIB-000025', 'N-05', CURRENT_DATE - 500, 14.50, 'good',    'active'),
 (26, 17, 'LIB-000026', 'C-03', CURRENT_DATE - 400, 45.00, 'good',    'active'),
 (27, 17, 'LIB-000027', 'C-03', CURRENT_DATE - 400, 45.00, 'worn',    'active'),
 (28, 18, 'LIB-000028', 'C-05', CURRENT_DATE - 400, 95.00, 'good',    'active'),
 (29, 18, 'LIB-000029', 'C-05', CURRENT_DATE - 400, 95.00, 'good',    'active'),
 (30, 18, 'LIB-000030', 'C-05', CURRENT_DATE - 100, 95.00, 'new',     'active'),
 (31, 19, 'LIB-000031', 'C-08', CURRENT_DATE - 350, 55.00, 'good',    'active'),
 (32, 20, 'LIB-000032', 'F-18', CURRENT_DATE - 300, 13.50, 'good',    'active'),
 (33, 21, 'LIB-000033', 'F-02', CURRENT_DATE - 300, 12.00, 'good',    'active'),
 (34, 21, 'LIB-000034', 'F-02', CURRENT_DATE - 300, 12.00, 'damaged', 'active'),
 (35, 22, 'LIB-000035', 'H-03', CURRENT_DATE - 200, 19.00, 'good',    'active'),
 (36, 23, 'LIB-000036', 'F-11', CURRENT_DATE - 200, 10.00, 'good',    'active'),
 (37,  2, 'LIB-000037', 'F-31', CURRENT_DATE - 900, 18.00, 'damaged', 'repair'),
 (38,  7, 'LIB-000038', 'F-15', CURRENT_DATE - 760,  9.00, 'good',    'lost'),
 (39, 24, 'LIB-000039', 'P-02', CURRENT_DATE -  20, 11.00, 'new',     'active'),
 (40, 25, 'LIB-000040', 'H-01', CURRENT_DATE -  20, 16.00, 'new',     'active');

-- ---------------------------------------------------------------------
-- Loans: 16 still out (6 of them overdue) + 18 returned (history)
-- ---------------------------------------------------------------------
INSERT INTO loans (loan_id, copy_id, member_id, loaned_on, due_on, returned_on, renewals) VALUES
 -- open loans
 ( 1,  8,  2, CURRENT_DATE - 22, CURRENT_DATE -  8, NULL, 0),  -- Great Expectations, Murad   (overdue)
 ( 2,  3,  1, CURRENT_DATE -  7, CURRENT_DATE +  7, NULL, 0),  -- Moby-Dick, Leyla
 ( 3, 12,  3, CURRENT_DATE - 14, CURRENT_DATE + 14, NULL, 0),  -- A Tale of Two Cities, Nigar
 ( 4, 28,  4, CURRENT_DATE - 10, CURRENT_DATE +  4, NULL, 0),  -- Database System Concepts, Elvin
 ( 5, 29,  7, CURRENT_DATE - 20, CURRENT_DATE -  6, NULL, 0),  -- Database System Concepts, Gunel (overdue)
 ( 6, 30, 10, CURRENT_DATE -  3, CURRENT_DATE + 11, NULL, 0),  -- Database System Concepts, Kamran
 ( 7, 19,  6, CURRENT_DATE - 40, CURRENT_DATE - 12, NULL, 0),  -- War and Peace, Rashad      (overdue)
 ( 8, 32,  5, CURRENT_DATE - 18, CURRENT_DATE -  4, NULL, 0),  -- Good Omens, Aysel          (overdue)
 ( 9, 26,  8, CURRENT_DATE -  5, CURRENT_DATE +  9, NULL, 0),  -- The C Programming Language, Tural
 (10, 13,  9, CURRENT_DATE -  2, CURRENT_DATE + 12, NULL, 0),  -- Jane Eyre, Sabina
 (11, 31, 11, CURRENT_DATE - 30, CURRENT_DATE -  2, NULL, 0),  -- SICP, Lala                 (overdue)
 (12, 22, 13, CURRENT_DATE -  1, CURRENT_DATE + 13, NULL, 0),  -- The Republic, Narmin
 (13, 15,  1, CURRENT_DATE - 12, CURRENT_DATE +  2, NULL, 0),  -- Wuthering Heights, Leyla (due soon)
 (14, 35, 15, CURRENT_DATE -  9, CURRENT_DATE + 19, NULL, 0),  -- Guns, Germs, and Steel, Samira
 (15, 20, 16, CURRENT_DATE -  6, CURRENT_DATE +  8, NULL, 0),  -- Crime and Punishment, Javid (blocked by fines)
 (16, 23, 12, CURRENT_DATE - 45, CURRENT_DATE - 31, NULL, 0),  -- A Brief History of Time, Orkhan (overdue, suspended)
 -- returned loans (history)
 (17,  1,  1, CURRENT_DATE - 60, CURRENT_DATE - 46, CURRENT_DATE - 50, 0),
 (18,  5,  2, CURRENT_DATE - 55, CURRENT_DATE - 41, CURRENT_DATE - 36, 0),  -- 5 days late
 (19, 10,  4, CURRENT_DATE - 50, CURRENT_DATE - 36, CURRENT_DATE - 37, 0),
 (20, 16,  5, CURRENT_DATE - 48, CURRENT_DATE - 34, CURRENT_DATE - 28, 0),  -- 6 days late
 (21,  6,  6, CURRENT_DATE - 90, CURRENT_DATE - 62, CURRENT_DATE - 65, 0),
 (22,  9,  7, CURRENT_DATE - 44, CURRENT_DATE - 30, CURRENT_DATE - 31, 0),  -- returned damaged
 (23, 33,  8, CURRENT_DATE - 40, CURRENT_DATE - 26, CURRENT_DATE - 23, 0),  -- 3 days late
 (24, 36,  9, CURRENT_DATE - 38, CURRENT_DATE - 24, CURRENT_DATE - 25, 0),
 (25, 25, 10, CURRENT_DATE - 35, CURRENT_DATE - 21, CURRENT_DATE - 14, 0),  -- 7 days late
 (26, 27, 12, CURRENT_DATE - 80, CURRENT_DATE - 66, CURRENT_DATE - 41, 0),  -- 25 days late
 (27,  2, 13, CURRENT_DATE - 33, CURRENT_DATE - 19, CURRENT_DATE - 20, 0),
 (28, 11, 14, CURRENT_DATE - 70, CURRENT_DATE - 56, CURRENT_DATE - 50, 0),  -- 6 days late
 (29, 17, 15, CURRENT_DATE - 29, CURRENT_DATE -  1, CURRENT_DATE -  3, 0),
 (30, 34, 16, CURRENT_DATE - 27, CURRENT_DATE - 13, CURRENT_DATE - 13, 0),  -- returned damaged
 (31,  3,  3, CURRENT_DATE - 50, CURRENT_DATE - 22, CURRENT_DATE - 25, 0),
 (32, 12,  2, CURRENT_DATE - 45, CURRENT_DATE - 31, CURRENT_DATE - 30, 0),  -- 1 day late
 (33, 28,  1, CURRENT_DATE - 40, CURRENT_DATE - 26, CURRENT_DATE - 26, 0),
 (34,  5, 11, CURRENT_DATE - 15, CURRENT_DATE + 13, CURRENT_DATE -  1, 0);  -- Frankenstein back yesterday

-- ---------------------------------------------------------------------
-- Fines (amount = days late x daily_fine of the member's type, or a
-- damage charge). Paid and unpaid examples.
-- ---------------------------------------------------------------------
INSERT INTO fines (fine_id, loan_id, reason, days_late, amount, issued_on, paid_on) VALUES
 (1, 18, 'overdue',  5, 1.00, CURRENT_DATE - 36, CURRENT_DATE - 30),  -- Murad   (Student 0.20/day)
 (2, 20, 'overdue',  6, 3.00, CURRENT_DATE - 28, NULL),               -- Aysel   (Public 0.50/day)
 (3, 23, 'overdue',  3, 0.60, CURRENT_DATE - 23, CURRENT_DATE - 23),  -- Tural
 (4, 25, 'overdue',  7, 1.40, CURRENT_DATE - 14, NULL),               -- Kamran
 (5, 26, 'overdue', 25, 5.00, CURRENT_DATE - 41, NULL),               -- Orkhan
 (6, 28, 'overdue',  6, 3.00, CURRENT_DATE - 50, CURRENT_DATE - 50),  -- Farid
 (7, 32, 'overdue',  1, 0.20, CURRENT_DATE - 30, NULL),               -- Murad
 (8, 22, 'damage', NULL, 4.50, CURRENT_DATE - 31, NULL),              -- Gunel  (water-damaged Walden)
 (9, 30, 'damage', NULL, 6.00, CURRENT_DATE - 13, NULL);              -- Javid  (torn pages) -> over his 5.00 limit

-- ---------------------------------------------------------------------
-- Reservations (holds)
-- ---------------------------------------------------------------------
INSERT INTO reservations (reservation_id, book_id, member_id, reserved_at, status, copy_id, ready_until) VALUES
 (1, 18, 13, now() - INTERVAL '2 days',  'pending',   NULL, NULL),              -- Database System Concepts: queue #1
 (2, 18, 15, now() - INTERVAL '1 day',   'pending',   NULL, NULL),              --                           queue #2
 (3,  5,  3, now() - INTERVAL '5 days',  'pending',   NULL, NULL),              -- Great Expectations
 (4, 12,  4, now() - INTERVAL '3 days',  'pending',   NULL, NULL),              -- War and Peace
 (5,  3,  8, now() - INTERVAL '4 days',  'ready',     5,    CURRENT_DATE + 2),  -- Frankenstein set aside for Tural
 (6,  7,  5, now() - INTERVAL '20 days', 'cancelled', NULL, NULL),
 (7, 11, 14, now() - INTERVAL '60 days', 'expired',   18,   CURRENT_DATE - 55),
 (8, 22, 15, now() - INTERVAL '12 days', 'fulfilled', 35,   CURRENT_DATE - 8);

-- ---------------------------------------------------------------------
-- Explicit ids were used above, so move every identity past them.
-- ---------------------------------------------------------------------
SELECT setval(pg_get_serial_sequence('library.membership_types', 'membership_type_id'), (SELECT max(membership_type_id) FROM membership_types));
SELECT setval(pg_get_serial_sequence('library.members',      'member_id'),      (SELECT max(member_id)      FROM members));
SELECT setval(pg_get_serial_sequence('library.publishers',   'publisher_id'),   (SELECT max(publisher_id)   FROM publishers));
SELECT setval(pg_get_serial_sequence('library.categories',   'category_id'),    (SELECT max(category_id)    FROM categories));
SELECT setval(pg_get_serial_sequence('library.authors',      'author_id'),      (SELECT max(author_id)      FROM authors));
SELECT setval(pg_get_serial_sequence('library.books',        'book_id'),        (SELECT max(book_id)        FROM books));
SELECT setval(pg_get_serial_sequence('library.copies',       'copy_id'),        (SELECT max(copy_id)        FROM copies));
SELECT setval(pg_get_serial_sequence('library.loans',        'loan_id'),        (SELECT max(loan_id)        FROM loans));
SELECT setval(pg_get_serial_sequence('library.fines',        'fine_id'),        (SELECT max(fine_id)        FROM fines));
SELECT setval(pg_get_serial_sequence('library.reservations', 'reservation_id'), (SELECT max(reservation_id) FROM reservations));

COMMIT;

-- Quick row counts
SELECT 'membership_types' AS table_name, count(*) FROM membership_types UNION ALL
SELECT 'members',      count(*) FROM members      UNION ALL
SELECT 'publishers',   count(*) FROM publishers   UNION ALL
SELECT 'categories',   count(*) FROM categories   UNION ALL
SELECT 'authors',      count(*) FROM authors      UNION ALL
SELECT 'books',        count(*) FROM books        UNION ALL
SELECT 'book_authors', count(*) FROM book_authors UNION ALL
SELECT 'copies',       count(*) FROM copies       UNION ALL
SELECT 'loans',        count(*) FROM loans        UNION ALL
SELECT 'fines',        count(*) FROM fines        UNION ALL
SELECT 'reservations', count(*) FROM reservations;
