-- =====================================================================
--  Runs every script in order with psql:
--     psql -U postgres -d library_db -f 00_run_all.sql
--  (In pgAdmin, open and run 01..05 one after another instead.)
-- =====================================================================
\set ON_ERROR_STOP on
\ir 01_schema.sql
\ir 02_seed_data.sql
\ir 03_queries.sql
\ir 04_views_routines.sql
\ir 05_tests.sql
