# sourced by the scripts: refuse anything that is not a local Postgres, then create a scratch database
guard_local() {
  : "${DATABASE_URL:?set DATABASE_URL to a LOCAL Postgres admin connection, e.g. postgresql://postgres:postgres@localhost:54329/postgres}"
  host="$(printf '%s' "$DATABASE_URL" | sed -E 's#^[a-z]+://([^@/]*@)?(\[[^]]*\]|[^:/?]*).*#\2#')"
  case "$host" in localhost|127.0.0.1|'[::1]'|'') ;; *) echo "REFUSED: host '$host' is not local. These scripts create and drop databases." >&2; exit 2;; esac
  base="${DATABASE_URL%%\?*}"; admin="${base%/*}/postgres"
}
scratch_db() {
  db="dts_assess_$(date +%s)_$RANDOM"; scratch="${base%/*}/$db"
  psql "$admin" -v ON_ERROR_STOP=1 -qc "create database \"$db\"" >/dev/null
  trap 'psql "$admin" -qc "drop database if exists \"$db\" with (force)" >/dev/null 2>&1 || true' EXIT
  psql "$scratch" -v ON_ERROR_STOP=1 -q -X -f "$ROOT/database/fixtures/stub-supabase.sql" >/dev/null
}
