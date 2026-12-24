-- Structural projection only. Omit free-form expressions, literals, owners, comments and bodies.
BEGIN READ ONLY;
SET LOCAL search_path=pg_catalog;
\pset tuples_only on
\pset format unaligned
\o metadata.json
WITH app AS (
 SELECT c.oid,format('%I.%I',n.nspname,c.relname) AS name
 FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
 WHERE c.relkind IN ('r','p') AND n.nspname !~ '^pg_' AND n.nspname<>'information_schema'
)
SELECT coalesce(json_agg(json_build_object('name',name,'columns',
 (SELECT string_agg(format('%I %s%s',a.attname,format_type(a.atttypid,a.atttypmod),CASE WHEN a.attnotnull THEN ' NOT NULL' ELSE '' END),E',\n  ' ORDER BY a.attnum)
 FROM pg_attribute a WHERE a.attrelid=app.oid AND a.attnum>0 AND NOT a.attisdropped),
 'constraints',(SELECT json_agg(pg_get_constraintdef(k.oid) ORDER BY k.conname) FROM pg_constraint k WHERE k.conrelid=app.oid AND k.contype IN ('f','p','u'))) ORDER BY name),'[]'::json) FROM app;
\o
ROLLBACK;
