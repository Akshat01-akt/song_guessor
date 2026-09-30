#!/usr/bin/env bash
# Copies the local Docker Postgres (schema + data + alembic_version) into an
# empty Supabase project, then checks every table's row count matches.
#
# Usage (from anywhere, with the docker compose stack running):
#   SUPABASE_DB_URL='postgresql://postgres.<ref>:<password>@<host>.pooler.supabase.com:5432/postgres?sslmode=require' \
#     backend/scripts/migrate_to_supabase.sh
#
# Use the *Session pooler* string (port 5432) from Supabase → Connect — the
# direct db.<ref>.supabase.co host is IPv6-only, and the transaction pooler
# (6543) can't run a restore. URL-encode special characters in the password.
set -euo pipefail

: "${SUPABASE_DB_URL:?Set SUPABASE_DB_URL to the Supabase session pooler connection string}"

COMPOSE_FILE="$(cd "$(dirname "$0")/.." && pwd)/docker-compose.yml"
LOCAL_DB_USER=songguessor
LOCAL_DB_NAME=songguessor
DUMP_FILE="songguessor_$(date +%Y%m%d_%H%M%S).dump"

# Runs a command inside the local postgres container, which has the pg 17 tools.
pg() { docker compose -f "$COMPOSE_FILE" exec -T postgres "$@"; }

COUNT_ROWS_SQL="
select table_name || ' ' || (xpath('/row/c/text()',
  query_to_xml(format('select count(*) as c from public.%I', table_name), false, true, '')))[1]::text
from information_schema.tables
where table_schema = 'public' and table_type = 'BASE TABLE'
order by table_name;"

echo "==> Checking the Supabase database is empty"
existing=$(pg psql "$SUPABASE_DB_URL" -Atc \
  "select count(*) from information_schema.tables where table_schema = 'public'")
if [ "$existing" != "0" ]; then
  echo "Supabase already has $existing table(s) in public — refusing to overwrite. Aborting." >&2
  exit 1
fi

echo "==> Dumping local database to $DUMP_FILE (kept as a backup)"
pg pg_dump -U "$LOCAL_DB_USER" -d "$LOCAL_DB_NAME" -Fc --no-owner --no-privileges > "$DUMP_FILE"

echo "==> Restoring into Supabase (single transaction — all or nothing)"
pg pg_restore --no-owner --no-privileges --single-transaction --exit-on-error \
  -d "$SUPABASE_DB_URL" < "$DUMP_FILE"

# Supabase exposes the public schema through its Data API, which anyone holding
# the (public) anon key can call. RLS with no policies blocks that; the backend
# connects as the table owner, so it is unaffected.
echo "==> Enabling row level security on every table"
pg psql "$SUPABASE_DB_URL" -v ON_ERROR_STOP=1 -qc "
do \$\$
declare t text;
begin
  for t in select tablename from pg_tables where schemaname = 'public' loop
    execute format('alter table public.%I enable row level security', t);
  end loop;
end \$\$;"

echo "==> Comparing row counts"
local_counts=$(pg psql -U "$LOCAL_DB_USER" -d "$LOCAL_DB_NAME" -Atc "$COUNT_ROWS_SQL")
remote_counts=$(pg psql "$SUPABASE_DB_URL" -Atc "$COUNT_ROWS_SQL")
if [ "$local_counts" != "$remote_counts" ]; then
  echo "Row counts differ!" >&2
  diff <(echo "$local_counts") <(echo "$remote_counts") >&2 || true
  exit 1
fi
echo "$remote_counts" | column -t
echo "==> Done. Every table matches."
