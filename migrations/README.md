# Release gate

No RDS migration is authorized or inferred. Keep approved RDS deltas here only after reviewing the catalog and the migration plan. The local-only rehearsal below is unrelated to live version numbers.

Use an external release ledger per database (version, immutable SHA-256, applied_at, actor) after confirming whether a ledger already exists. The target schema_migrations table tracks per-organization data revisions only. Reject changed checksums and unknown starting versions. Never mix bootstrap and upgrades.
