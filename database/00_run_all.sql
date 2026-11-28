-- =====================================================================
--  Runs every script in order with psql:
--     psql -U postgres -d library_db -f 00_run_all.sql
--  (In pgAdmin, open and run 01..05 one after another instead.)
-- =====================================================================
\set ON_ERROR_STOP on
\i 01_schema.sql
\i 02_seed_data.sql
\i 03_queries.sql
\i 04_views_routines.sql
\i 05_tests.sql
