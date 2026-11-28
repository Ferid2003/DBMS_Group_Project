# Old Reading Room – Library Management System

DBMS group project (Fall 2026). Topic: **Library Management System**: books, copies, authors,
categories, members, loans, holds and fines. Expected demo: check out a book, handle returns,
identify overdue loans.

```
DBMS_Group_Project/
├── database/                  ← the graded SQL (PostgreSQL 17, runs from scratch, re-runnable)
│   ├── 00_run_all.sql         psql helper that runs 01 → 05
│   ├── 01_schema.sql          11 tables, PK/FK/UNIQUE/NOT NULL/CHECK, 11 indexes
│   ├── 02_seed_data.sql       reproducible sample data (dates relative to today)
│   ├── 03_queries.sql         16 queries: joins (inner/outer/full), GROUP BY/HAVING, subqueries, CTE, window functions
│   ├── 04_views_routines.sql  5 views, 7 functions, 6 triggers (all 13 business rules)
│   └── 05_tests.sql           45 valid/invalid tests + COMMIT / ROLLBACK / SAVEPOINT demos
├── docs/
│   ├── er_diagram.pdf / .png / .svg   ER diagram (crow's foot)
│   ├── Technical_Report.docx          the report (fill in team names / IDs on the cover)
│   ├── Impact_Brief.docx              one-page impact / start-up brief
│   └── screenshots/                   UI screenshots of every workflow
└── backend/                   ← Java 21 + Spring Boot 4.1 app (serves the UI too)
    └── src/main/java/com/library/{entity,repository,service,controller}
        src/main/resources/static/      HTML/CSS/JS user interface
```

## 1. Database (pgAdmin 4)

1. Install PostgreSQL 17 (with pgAdmin 4).
2. In pgAdmin: right-click **Databases → Create → Database…**, name it `library_db`.
3. Open **Query Tool** on `library_db` and run, in this order:
   `01_schema.sql` → `02_seed_data.sql` → `03_queries.sql` → `04_views_routines.sql` → `05_tests.sql`.
   (pgAdmin shows only the last result grid of a script. To see each query, select it and press F5.
   In `05_tests.sql`, run PART 1 and PART 2 one at a time to see the PASS/FAIL grids.)

Or with psql: `psql -U postgres -d library_db -f database/00_run_all.sql` (run from inside `database/`).

Everything lives in the schema `library`. Re-running `01` rebuilds it, and re-running `02` resets the demo data.

## 2. Application

Needs **JDK 21** (for example Eclipse Temurin 21). Maven is not needed; the wrapper downloads it.

```powershell
cd backend
$env:DB_PASSWORD = "your-postgres-password"     # defaults: user postgres, db localhost:5432/library_db
.\mvnw.cmd spring-boot:run                       # macOS/Linux: ./mvnw spring-boot:run
```

Other settings: `DB_URL` (default `jdbc:postgresql://localhost:5432/library_db?currentSchema=library`),
`DB_USER` (default `postgres`), `PORT` (default `8080`).

Open **http://localhost:8080**. The demo accounts all use the password `library123`:

| Account | Role | Situation in the seed data |
|---|---|---|
| `leyla.aliyeva@example.com` | member (Student, 3 books max) | 2 books out, can borrow 1 more |
| `librarian@example.com` | librarian | sees the Desk page, can lend to / return for anyone |
| `murad.hasanov@example.com` | member | has an overdue book, so borrowing is blocked |
| `javid.guliyev@example.com` | member | 6.00 AZN unpaid (limit 5.00), so borrowing is blocked |
| `tural.abbasov@example.com` | member | a copy of *Frankenstein* is set aside for his hold |

## 3. Demo script (about 3 minutes)

1. **Check out.** Sign in as Leyla, open **Catalog**, search `austen`, open *Pride and Prejudice*, press
   **Borrow this book** (the "Lent out" stamp appears). Then open *The Origin of Species* and press Borrow:
   the database refuses with "The loan limit of 3 books has been reached." (BR5)
2. **Return.** Open **Loans** and press **Mark as returned** on one of Leyla's books. Other people's
   books are locked.
3. **Overdue + fines.** Sign out and sign in as the librarian. The **Desk** lists overdue loans with
   contacts and fine so far (`v_overdue_loans`). Return *Great Expectations* (8 days late): a 1.60 AZN
   fine is created by a trigger, and Nigar's hold becomes ready. In the Catalog, try to lend
   *Oliver Twist* to Javid Guliyev: refused because of unpaid fines. Mark his fine as paid and try again.
4. **Holds.** As a member, open *Database System Concepts* (all copies out) and press **Place a hold**.

## 4. Backend at a glance

| Layer | What it does |
|---|---|
| `entity` | One JPA entity per table + read-only (`@Immutable`) entities for the views |
| `repository` | Spring Data repositories + `CirculationRepository` (JdbcTemplate) calling `fn_checkout`, `fn_return_loan`, `fn_renew_loan`, … |
| `service` | Session login (BCrypt, HTTP session, no OAuth/JWT), ownership checks, one transaction per action |
| `controller` | REST API under `/api/*` + `ApiExceptionHandler` (PostgreSQL SQLSTATE → HTTP status + message) |

Main endpoints: `POST /api/auth/register|login|logout`, `GET /api/auth/me`, `GET /api/books?q=&categoryId=`,
`GET /api/books/{id}`, `GET|POST /api/loans`, `POST /api/loans/{id}/return|renew`, `GET /api/loans/history`,
`GET /api/reservations/mine`, `POST /api/reservations`, `POST /api/reservations/{id}/cancel`,
`GET /api/fines/mine|unpaid`, `POST /api/fines/{id}/pay`, `GET /api/members`, `POST /api/members/{id}/status`, `GET /api/stats`.

The UI follows the "Old Reading Room" design (Home, Catalog, Loans, Sign in, Register). The pages added
for the extra functionality use the same style: **My card** (loans, holds, fines, history) and **Desk** (librarians).
Fonts load from Google Fonts, so the PC needs internet access during the demo; without it, the pages fall back to Georgia.
