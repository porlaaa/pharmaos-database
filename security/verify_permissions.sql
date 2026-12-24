\set ON_ERROR_STOP on
BEGIN READ ONLY;
SET LOCAL search_path=pg_catalog;
SELECT current_user,current_database(),version();
-- Reject even NOINHERIT memberships (SET ROLE), ownership, PUBLIC grants and callable privileged routines.
DO $$
BEGIN
 IF current_user<>session_user OR current_user='pharmaosadmin'
 OR EXISTS(SELECT FROM pg_roles WHERE rolname=current_user AND
 (rolsuper OR rolcreaterole OR rolcreatedb OR rolreplication OR rolbypassrls OR NOT rolcanlogin))
 OR EXISTS(SELECT FROM pg_auth_members WHERE member=current_user::regrole)
 OR has_database_privilege(current_database(),'CREATE')
 OR EXISTS(SELECT FROM pg_namespace WHERE has_schema_privilege(oid,'CREATE') AND nspname !~ '^pg_temp_')
 OR EXISTS(SELECT FROM pg_shdepend WHERE refclassid='pg_authid'::regclass AND refobjid=current_user::regrole AND deptype='o' AND dbid IN (0,(SELECT oid FROM pg_database WHERE datname=current_database())))
 OR EXISTS(SELECT FROM pg_class WHERE CASE WHEN relkind IN ('r','p','v','m','f') AND relpersistence<>'t' AND relnamespace NOT IN ('pg_catalog'::regnamespace,'information_schema'::regnamespace) THEN
 (has_table_privilege(oid,'INSERT,UPDATE,DELETE,TRUNCATE,REFERENCES,TRIGGER') OR has_any_column_privilege(oid,'INSERT,UPDATE,REFERENCES')) ELSE false END)
 OR EXISTS(SELECT FROM pg_class WHERE CASE WHEN relkind='S' THEN has_sequence_privilege(oid,'USAGE,UPDATE') ELSE false END)
 OR EXISTS(SELECT FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace
 WHERE n.nspname NOT IN ('pg_catalog','information_schema') AND p.prosecdef AND has_function_privilege(p.oid,'EXECUTE') AND has_schema_privilege(n.oid,'USAGE'))
 THEN RAISE EXCEPTION 'Unsafe privileges or membership. Stop for DBA review.'; END IF;
END $$;
SELECT nspname,has_schema_privilege(oid,'USAGE') AS readable FROM pg_namespace WHERE nspname !~ '^pg_';
ROLLBACK;
