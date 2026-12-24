SELECT datname,CASE WHEN has_database_privilege(oid,'CONNECT') THEN pg_database_size(oid) END bytes FROM pg_database WHERE NOT datistemplate;
SELECT c.oid::regclass,pg_total_relation_size(c.oid) bytes FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace WHERE relkind IN ('r','m') AND nspname !~ '^(pg_|information_schema)';
SELECT adrelid::regclass,adnum,CASE WHEN pg_get_expr(adbin,adrelid) IN ('now()','CURRENT_TIMESTAMP','gen_random_uuid()','true','false','0','1') THEN pg_get_expr(adbin,adrelid) ELSE '[review locally]' END AS safe_default FROM pg_attrdef;
SELECT p.oid::regprocedure,p.prosecdef,p.provolatile FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace WHERE nspname !~ '^(pg_|information_schema)';
SELECT tgrelid::regclass,tgname,tgfoid::regprocedure,tgenabled FROM pg_trigger WHERE NOT tgisinternal;
SELECT schemaname,tablename,policyname,cmd,permissive FROM pg_policies;
SELECT rolname,rolcanlogin,rolinherit FROM pg_roles WHERE rolcanlogin;
SELECT conrelid::regclass,conname FROM pg_constraint WHERE NOT convalidated;
