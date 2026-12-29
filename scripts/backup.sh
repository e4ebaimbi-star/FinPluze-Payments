#!/bin/bash
set -Eeuo pipefail
umask 077

# PostgreSQL backup configuration
CONTAINER_NAME="finpulze-postgres"
DB_NAME="test_db"
DB_USER="test_user"
BACKUP_DIR="/home/ec2-user/backups/finpulze"

# S3 bucket name must be supplied through the environment
: "${S3_BUCKET:?S3_BUCKET environment variable is required}"

TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
BACKUP_FILE="${BACKUP_DIR}/${DB_NAME}_${TIMESTAMP}.sql"

mkdir -p "$BACKUP_DIR"

# Create a temporary file for the database dump
TEMP_FILE=$(mktemp "${BACKUP_DIR}/.${DB_NAME}_${TIMESTAMP}.XXXXXX.tmp")

# Remove incomplete temporary files on exit
trap 'rm -f "$TEMP_FILE"' EXIT

echo "Starting PostgreSQL backup..."

# Create database dump
docker exec "$CONTAINER_NAME" pg_dump -U "$DB_USER" "$DB_NAME" > "$TEMP_FILE"

# Ensure the dump is not empty
test -s "$TEMP_FILE"

# Rename only after a successful dump
mv "$TEMP_FILE" "$BACKUP_FILE"

echo "Database dump created successfully."

# Upload using the EC2 instance IAM role
aws s3 cp "$BACKUP_FILE" \
  "s3://${S3_BUCKET}/postgres-backups/"

echo "Backup completed successfully: $BACKUP_FILE"