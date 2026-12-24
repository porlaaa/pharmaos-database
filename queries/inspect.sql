-- Run with psql -X -f inspect.sql on an approved connection.
-- Optional: -v exact_counts=on for visible rows per physical table.
\set ON_ERROR_STOP on
\pset pager off
\pset null '(null)'
\if :{?exact_counts}
\else
  \set exact_counts off
\endif

BEGIN ISOLATION LEVEL REPEATABLE READ READ ONLY;
SET LOCAL lock_timeout = '2s';
SET LOCAL statement_timeout = '20s';
SET LOCAL idle_in_transaction_session_timeout = '30s';

\echo === Session before restricting search_path ===
SELECT version(), current_database(), current_user, current_schema(),
       current_schemas(false), current_setting('search_path') AS search_path,
       current_setting('transaction_read_only') AS read_only, now() AS inspected_at,
       (SELECT ssl FROM pg_catalog.pg_stat_ssl WHERE pid = pg_catalog.pg_backend_pid()) AS ssl;
SET LOCAL search_path = pg_catalog;
\ir catalog.sql

\echo === Schemas and access ===
SELECT nspname, has_schema_privilege(oid,'USAGE') AS can_use
FROM pg_namespace
WHERE nspname !~ '^pg_' AND nspname <> 'information_schema'
ORDER BY 1;

\echo === Extensions ===
SELECT extname, extversion, extnamespace::regnamespace AS installed_in
FROM pg_extension ORDER BY 1;

\echo === Objects: r table, p partitioned, f foreign, v view, m materialized view ===
SELECT n.nspname, c.relname, c.relkind, c.relispartition,
       c.relrowsecurity, c.relforcerowsecurity,
       has_table_privilege(c.oid,'SELECT') AS can_select,
       CASE WHEN c.relkind IN ('r','m') AND c.reltuples >= 0
            THEN c.reltuples::bigint END AS estimated_rows
FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
WHERE n.nspname !~ '^pg_' AND n.nspname <> 'information_schema'
  AND c.relkind IN ('r','p','f','v','m')
ORDER BY 1,2;

\echo === Columns (default expressions omitted to avoid exposing literals) ===
SELECT n.nspname, c.relname, a.attnum, a.attname,
       format_type(a.atttypid,a.atttypmod) AS data_type,
       a.attnotnull, a.atthasdef, a.attidentity
FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
JOIN pg_attribute a ON a.attrelid=c.oid
WHERE n.nspname !~ '^pg_' AND n.nspname <> 'information_schema'
  AND c.relkind IN ('r','p','f','v','m') AND a.attnum>0 AND NOT a.attisdropped
ORDER BY 1,2,3;

\echo === Constraints: p primary, f foreign, u unique, c check, x exclusion ===
SELECT n.nspname, NULLIF(k.conrelid,0)::regclass AS relation,
       NULLIF(k.contypid,0)::regtype AS domain_type,
       k.conname, k.contype, k.convalidated, k.condeferrable, k.condeferred,
       NULLIF(k.confrelid,0)::regclass AS referenced_table,
       pg_get_constraintdef(k.oid) AS definition
FROM pg_constraint k JOIN pg_namespace n ON n.oid=k.connamespace
WHERE n.nspname !~ '^pg_' AND n.nspname <> 'information_schema'
ORDER BY 1,2,4;

\echo === Partition and inheritance relationships ===
SELECT i.inhparent::regclass AS parent, i.inhrelid::regclass AS child
FROM pg_inherits i JOIN pg_class c ON c.oid=i.inhrelid
JOIN pg_namespace n ON n.oid=c.relnamespace
WHERE n.nspname !~ '^pg_' AND n.nspname <> 'information_schema'
  AND c.relkind IN ('r','p','f')
ORDER BY 1,2;

\echo === Indexes ===
SELECT n.nspname, c.relname, i.indisvalid, i.indisready,
       pg_get_indexdef(i.indexrelid) AS definition
FROM pg_index i JOIN pg_class c ON c.oid=i.indrelid
JOIN pg_namespace n ON n.oid=c.relnamespace
WHERE n.nspname !~ '^pg_' AND n.nspname <> 'information_schema'
ORDER BY 1,2,5;

\echo === Sequences (no nextval calls) ===
SELECT schemaname, sequencename, data_type, start_value, min_value,
       max_value, increment_by, cycle, cache_size
FROM pg_sequences
WHERE schemaname !~ '^pg_' AND schemaname <> 'information_schema'
ORDER BY 1,2;

\echo === View dependencies (definitions omitted) ===
SELECT DISTINCT v.oid::regclass AS view_name, t.oid::regclass AS depends_on
FROM pg_rewrite r JOIN pg_class v ON v.oid=r.ev_class
JOIN pg_namespace n ON n.oid=v.relnamespace
JOIN pg_depend d ON d.classid='pg_rewrite'::regclass AND d.objid=r.oid
JOIN pg_class t ON d.refclassid='pg_class'::regclass AND t.oid=d.refobjid
WHERE n.nspname !~ '^pg_' AND n.nspname <> 'information_schema'
  AND v.relkind IN ('v','m') AND t.oid<>v.oid
ORDER BY 1,2;

\if :exact_counts
  \echo === Visible rows only, excluding inherited rows and foreign tables ===
  SELECT format('SELECT %L AS physical_table, count(*) AS visible_rows FROM ONLY %I.%I',
                format('%I.%I',n.nspname,c.relname),n.nspname,c.relname)
  FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
  WHERE n.nspname !~ '^pg_' AND n.nspname <> 'information_schema'
    AND c.relkind='r' AND has_schema_privilege(n.oid,'USAGE')
    AND has_table_privilege(c.oid,'SELECT')
  ORDER BY n.nspname,c.relname
  \gexec
\endif
ROLLBACK;
\echo === Inspection complete ===
