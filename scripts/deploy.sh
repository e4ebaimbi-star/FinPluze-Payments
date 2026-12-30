#!/bin/bash
set -Eeuo pipefail

# FinPluze safe application deployment
DEPLOY_DIR="/home/ec2-user/finpulze-deploy"
APP_DIR="${DEPLOY_DIR}/app"
ENV_FILE="/home/ec2-user/.config/finpulze/.env"

CONTAINER_NAME="finpulze-api"
PREVIOUS_CONTAINER="finpulze-api-previous"
DB_CONTAINER="finpulze-postgres"
NETWORK="finpulze-network"

IMAGE_TAG="${IMAGE_TAG:-latest}"
IMAGE_NAME="finpulze-api:${IMAGE_TAG}"

cd "$DEPLOY_DIR"

echo "Starting FinPluze deployment..."

# Validate application files
test -f "${APP_DIR}/Dockerfile" || {
    echo "ERROR: Application Dockerfile is missing."
    exit 1
}

# Validate protected environment file without displaying secrets
test -f "$ENV_FILE" || {
    echo "ERROR: Protected environment file is missing."
    exit 1
}

grep -q '^DATABASE_URL=.' "$ENV_FILE" || {
    echo "ERROR: DATABASE_URL is missing."
    exit 1
}

grep -q '^PAYMENT_GATEWAY_SECRET=.' "$ENV_FILE" || {
    echo "ERROR: PAYMENT_GATEWAY_SECRET is missing."
    exit 1
}

# Check Docker and database prerequisites
docker info >/dev/null 2>&1 || {
    echo "ERROR: Docker is not running."
    exit 1
}

docker inspect "$DB_CONTAINER" >/dev/null 2>&1 || {
    echo "ERROR: PostgreSQL container does not exist."
    exit 1
}

test "$(docker inspect -f '{{.State.Running}}' "$DB_CONTAINER")" = "true" || {
    echo "ERROR: PostgreSQL container is not running."
    exit 1
}

docker inspect -f '{{json .NetworkSettings.Networks}}' "$DB_CONTAINER" |
    grep -q "\"${NETWORK}\"" || {
    echo "ERROR: PostgreSQL is not connected to ${NETWORK}."
    exit 1
}

test -d "$APP_DIR" || exit 1
chmod 600 "$ENV_FILE"

# Build application image
echo "Loading prebuilt application image..."
IMAGE_ARCHIVE="${DEPLOY_DIR}/finpulze-image.tar"
test -s "$IMAGE_ARCHIVE" || {
  echo "ERROR: Docker image archive is missing."
  exit 1
}
docker load -i "$IMAGE_ARCHIVE"
docker image inspect "$IMAGE_NAME" >/dev/null

# Avoid overwriting an earlier rollback container
if docker inspect "$PREVIOUS_CONTAINER" >/dev/null 2>&1; then
    echo "ERROR: Previous rollback container already exists."
    exit 1
fi

OLD_CONTAINER_EXISTS=false

# Preserve the current API container for rollback
if docker inspect "$CONTAINER_NAME" >/dev/null 2>&1; then
    OLD_CONTAINER_EXISTS=true
    docker stop "$CONTAINER_NAME"
    docker rename "$CONTAINER_NAME" "$PREVIOUS_CONTAINER"
fi

rollback() {
    echo "Deployment failed. Attempting rollback..."

    docker rm -f "$CONTAINER_NAME" >/dev/null 2>&1 || true

    if [ "$OLD_CONTAINER_EXISTS" = true ]; then
        docker rename "$PREVIOUS_CONTAINER" "$CONTAINER_NAME"
        docker start "$CONTAINER_NAME"
        echo "Previous application container restored."
    fi
}

# Start the new application
if ! docker run -d \
    --name "$CONTAINER_NAME" \
    --network "$NETWORK" \
    --restart unless-stopped \
    --env-file "$ENV_FILE" \
    -p 127.0.0.1:8000:8000 \
    "$IMAGE_NAME"; then
    rollback
    exit 1
fi

# Check application health
echo "Checking application health..."

HEALTHY=false

for attempt in $(seq 1 12); do
    if docker exec "$CONTAINER_NAME" python -c \
        "import urllib.request; urllib.request.urlopen('http://127.0.0.1:8000/health', timeout=3)" \
        >/dev/null 2>&1; then
        HEALTHY=true
        break
    fi

    sleep 5
done

if [ "$HEALTHY" != true ]; then
    rollback
    exit 1
fi

# Remove previous container only after successful health check
if [ "$OLD_CONTAINER_EXISTS" = true ]; then
    docker rm "$PREVIOUS_CONTAINER"
fi

echo "SUCCESS: FinPluze API deployed and healthy."
