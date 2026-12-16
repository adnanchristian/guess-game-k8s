#!/bin/sh
# Container wiring only — waits for Postgres before starting Flask (no app logic change).
set -e
host="${FLASK_DB_HOST:-postgres}"
user="${FLASK_DB_USER:-postgres}"
db="${FLASK_DB_NAME:-postgres}"

echo "Waiting for Postgres at ${host}..."
i=0
while [ "$i" -lt 60 ]; do
  if python -c "
import os, sys
try:
    import psycopg2
    psycopg2.connect(
        dbname=os.environ.get('FLASK_DB_NAME','postgres'),
        user=os.environ.get('FLASK_DB_USER','postgres'),
        password=os.environ.get('FLASK_DB_PASSWORD','secretpass'),
        host=os.environ.get('FLASK_DB_HOST','postgres'),
        connect_timeout=3,
    ).close()
    sys.exit(0)
except Exception as e:
    sys.exit(1)
" 2>/dev/null; then
    echo "Postgres is ready."
    break
  fi
  i=$((i + 1))
  sleep 1
done

if [ "$i" -ge 60 ]; then
  echo "Postgres did not become ready in time." >&2
  exit 1
fi

exec "$@"
