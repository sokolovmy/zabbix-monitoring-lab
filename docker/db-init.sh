#!/bin/sh
# One-shot lab initializer. Runs after the shared PostgreSQL is healthy and
# the Zabbix servers have installed their schemas. For each database it:
#   1. enables native HTTP authentication (http_auth_enabled=1,
#      http_login_form=1, http_case_sensitive=0) — together with the
#      Authorization header injected by nginx this gives zero-click login;
#   2. points the default "Zabbix server" host agent interface at the
#      shared-agent container instead of 127.0.0.1, so the host's items
#      are actually collected.
# Idempotent: only re-points interfaces that still point at localhost.
set -u

DB_HOST="${DB_HOST:-db}"
DB_USER="${DB_USER:-zabbix}"
: "${DB_PASSWORD:?DB_PASSWORD is required}"
export PGPASSWORD="$DB_PASSWORD"

# $1 = database name. Returns 0 once the schema is installed (hosts table exists).
wait_schema() {
    db="$1"
    tries=0
    while [ "$tries" -lt 180 ]; do
        if psql -X -w -h "$DB_HOST" -U "$DB_USER" -d "$db" \
            -v ON_ERROR_STOP=1 -Atqc "SELECT 1 FROM hosts LIMIT 1" >/dev/null 2>&1; then
            return 0
        fi
        tries=$((tries + 5))
        sleep 5
    done
    return 1
}

# $1 = database name, $2 = zabbix major version (5|7|8)
apply_settings() {
    db="$1"
    version="$2"

    if [ "$version" = "8" ]; then
        # 8.0 stores frontend settings in the key/value "settings" table.
        psql -X -w -h "$DB_HOST" -U "$DB_USER" -d "$db" -v ON_ERROR_STOP=1 <<'SQL'
UPDATE settings SET value_int = 1 WHERE name IN ('http_auth_enabled', 'http_login_form');
UPDATE settings SET value_int = 0 WHERE name = 'http_case_sensitive';
SQL
    else
        # 5.0/7.0 use the single-row "config" table with one column per setting.
        psql -X -w -h "$DB_HOST" -U "$DB_USER" -d "$db" -v ON_ERROR_STOP=1 <<'SQL'
UPDATE config SET http_auth_enabled = 1, http_login_form = 1, http_case_sensitive = 0;
SQL
    fi

    psql -X -w -h "$DB_HOST" -U "$DB_USER" -d "$db" -v ON_ERROR_STOP=1 <<'SQL'
UPDATE interface i
   SET useip = 0, dns = 'shared-agent', ip = ''
  FROM hosts h
 WHERE h.hostid = i.hostid
   AND h.host = 'Zabbix server'
   AND i.type = 1
   AND i.useip = 1
   AND i.ip IN ('127.0.0.1', 'localhost');
SQL
}

rc=0
for spec in "zabbix5:5" "zabbix7:7" "zabbix8:8"; do
    db="${spec%%:*}"
    version="${spec##*:}"

    if wait_schema "$db"; then
        echo "** $db: schema ready, applying lab defaults"
        apply_settings "$db" "$version" || rc=1
    else
        echo "** $db: schema never appeared, skipping (check zabbix${version}-server logs)" >&2
        rc=1
    fi
done

[ "$rc" -eq 0 ] && echo "** db-init: done"
exit "$rc"
