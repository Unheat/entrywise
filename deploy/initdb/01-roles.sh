#!/bin/sh
# Creates the two database roles used by entrywise. Runs once, when the
# PostgreSQL data directory is first initialised (docker-entrypoint-initdb.d).
#
#   entrywise_owner  owns the schema and runs migrations. Used only by `entrywise migrate`.
#   entrywise_app    used by the running service. Least privilege: it cannot alter
#                  or delete history, and cannot change the schema.
#
# Required environment (set by docker-compose or by the test harness):
#   ENTRYWISE_OWNER_PASSWORD, ENTRYWISE_APP_PASSWORD
set -eu

: "${ENTRYWISE_OWNER_PASSWORD:?ENTRYWISE_OWNER_PASSWORD is required}"
: "${ENTRYWISE_APP_PASSWORD:?ENTRYWISE_APP_PASSWORD is required}"

# The heredoc is quoted, so the shell does not expand anything inside it; psql
# substitutes :'var' (as a quoted literal) and :"var" (as a quoted identifier).
psql -v ON_ERROR_STOP=1 \
  --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" \
  -v owner_pw="$ENTRYWISE_OWNER_PASSWORD" \
  -v app_pw="$ENTRYWISE_APP_PASSWORD" \
  -v dbname="$POSTGRES_DB" <<'SQL'
CREATE ROLE entrywise_owner LOGIN PASSWORD :'owner_pw';
CREATE ROLE entrywise_app   LOGIN PASSWORD :'app_pw';

-- The owner owns the database (and therefore the public schema in PostgreSQL 15+).
ALTER DATABASE :"dbname" OWNER TO entrywise_owner;

-- Only the two entrywise roles (and superusers) may connect.
REVOKE ALL ON DATABASE :"dbname" FROM PUBLIC;
GRANT CONNECT ON DATABASE :"dbname" TO entrywise_owner, entrywise_app;
SQL
