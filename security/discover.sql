\set ON_ERROR_STOP on
BEGIN READ ONLY;
SET LOCAL search_path=pg_catalog;
SELECT current_database(),pg_catalog.version(),ssl,pg_stat_ssl.version AS tls FROM pg_stat_ssl WHERE pid=pg_backend_pid();
SELECT datname FROM pg_database WHERE NOT datistemplate;
SELECT rolname,rolcanlogin,rolsuper,rolcreaterole,rolcreatedb,rolbypassrls FROM pg_roles WHERE rolcanlogin OR rolname LIKE 'pharmaos%';
SELECT member::regrole,roleid::regrole FROM pg_auth_members;
ROLLBACK;
