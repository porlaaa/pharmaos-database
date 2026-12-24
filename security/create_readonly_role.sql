-- DBA only, AFTER approval. Supply verified -v app_schema=... and -v app_table=...
\set ON_ERROR_STOP on
BEGIN;
SET LOCAL lock_timeout='2s';
CREATE ROLE pharmaos_readonly LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION NOBYPASSRLS NOINHERIT;
ALTER ROLE pharmaos_readonly SET default_transaction_read_only=on;
GRANT CONNECT ON DATABASE :"DBNAME" TO pharmaos_readonly;
GRANT USAGE ON SCHEMA :"app_schema" TO pharmaos_readonly;
GRANT SELECT ON TABLE :"app_schema".:"app_table" TO pharmaos_readonly;
-- Repeat only for individually reviewed tables. Never grant all future objects.
\password pharmaos_readonly
COMMIT;
