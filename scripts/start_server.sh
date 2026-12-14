cat > scripts/start_server.sh <<'EOF'
#!/bin/bash
set -euo pipefail

APP_DIR=/opt/taskflow

if [ ! -f "$APP_DIR/deployment.env" ]; then
    echo "deployment.env missing from CodeDeploy revision" >&2
    exit 1
fi

source "$APP_DIR/deployment.env"

: "${IMAGE_URI:?IMAGE_URI is required}"
: "${AWS_REGION:?AWS_REGION is required}"

echo "Logging in to Amazon ECR..."
aws ecr get-login-password --region "$AWS_REGION" | \
    docker login --username AWS --password-stdin "${IMAGE_URI%%/*}"

echo "Pulling TaskFlow Docker image..."
docker pull "$IMAGE_URI"

echo "Preparing SQLite database directory..."
mkdir -p /opt/taskflow-data
chown -R 10001:10001 /opt/taskflow-data
chmod 750 /opt/taskflow-data

echo "Removing previous TaskFlow container..."
docker rm -f taskflow 2>/dev/null || true

echo "Starting TaskFlow container..."
docker run -d \
    --name taskflow \
    --restart unless-stopped \
    -p 5000:5000 \
    -e SECRET_KEY="${TASKFLOW_SECRET_KEY:-change-this-secret-before-production}" \
    -v /opt/taskflow-data:/app/instance \
    "$IMAGE_URI"

echo "TaskFlow container started."
EOF
