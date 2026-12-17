#!/usr/bin/env bash
# Prints, as name=value lines, the test database a Pest job runs next to:
#
#   image       the service's image (empty: no service, GitHub skips it)
#   ports       the service's port mappings, as a JSON list
#   options     the service's docker create options (its health check)
#   env         the service's environment, as a JSON object
#   connection  the DB_* variables that point the tests at it, as a JSON object
#
# Usage: test-database.sh <database> <version>. <database> is none, mariadb,
# mysql or postgres; <version> is the image tag, empty for the engine's
# default. Every engine serves a `testing` database on 127.0.0.1, at its
# standard port, with no password (Sail's testing-database convention).
#
# The tag is passed to Docker as is: it is only checked against Docker's tag
# grammar, so a typo fails here and not as a pull error, and no list of valid
# versions has to be kept. The defaults are bumped by hand, with a release.
set -euo pipefail

database=${1-}
version=${2-}

fail() { echo "::error::$1" >&2; exit 1; }

health='--health-interval=5s --health-timeout=5s --health-retries=20'

case "$database" in
  none)
    [ -z "$version" ] || fail "database-version is \"$version\" but database is \"none\": set database too, or drop database-version"
    echo "image="
    echo "ports=[]"
    echo "options="
    echo "env={}"
    echo "connection={}"
    exit 0
    ;;
  mariadb)
    default=11; port=3306; user=root; connection=mariadb
    check='healthcheck.sh --connect --innodb_initialized'
    env='{"MARIADB_ALLOW_EMPTY_ROOT_PASSWORD":"yes","MARIADB_DATABASE":"testing"}'
    ;;
  mysql)
    default=9.7; port=3306; user=root; connection=mysql
    # Over TCP: the server that runs the init scripts listens on the socket only.
    check='mysqladmin ping -h 127.0.0.1 -uroot'
    env='{"MYSQL_ALLOW_EMPTY_PASSWORD":"yes","MYSQL_DATABASE":"testing"}'
    ;;
  postgres)
    default=18; port=5432; user=postgres; connection=pgsql
    # Over TCP, for the same reason as mysql.
    check='pg_isready -h 127.0.0.1 -U postgres -d testing'
    env='{"POSTGRES_HOST_AUTH_METHOD":"trust","POSTGRES_DB":"testing"}'
    ;;
  *)
    fail "database is \"$database\": expected none, mariadb, mysql or postgres"
    ;;
esac

tag=${version:-$default}
[[ "$tag" =~ ^[A-Za-z0-9_][A-Za-z0-9_.-]{0,127}$ ]] || fail "database-version is \"$tag\", which is not a Docker image tag"

echo "image=$database:$tag"
echo "ports=[\"$port:$port\"]"
echo "options=--health-cmd=\"$check\" $health"
echo "env=$env"
echo "connection={\"DB_CONNECTION\":\"$connection\",\"DB_HOST\":\"127.0.0.1\",\"DB_PORT\":\"$port\",\"DB_DATABASE\":\"testing\",\"DB_USERNAME\":\"$user\",\"DB_PASSWORD\":\"\"}"
