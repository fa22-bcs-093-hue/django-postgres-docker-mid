#!/usr/bin/env bash
set -euo pipefail

# Move to app root (repo mounted to /app)
cd /app

# Wait for DB to be ready (improves startup reliability)
echo "Waiting for Postgres to be ready..."
RETRIES=12
until pg_isready -h "${DATABASE_HOST:-db}" -p "${DATABASE_PORT:-5432}" -U "${DATABASE_USERNAME:-postgres}" -d "${DATABASE_NAME:-postgres}" >/dev/null 2>&1 || [ $RETRIES -le 0 ]; do
  echo "Postgres not ready. Sleeping 2s..."
  sleep 2
  ((RETRIES--))
done

# Run migrations
echo "Running migrations..."
python manage.py migrate --noinput

# Collect static files (noinput)
echo "Collecting static files..."
python manage.py collectstatic --noinput

# Start the app with gunicorn
echo "Starting Gunicorn..."
exec gunicorn my_docker_django_app.wsgi:application \
    --bind 0.0.0.0:8000 \
    --workers 3 \
    --access-logfile '-' \
    --error-logfile '-'
