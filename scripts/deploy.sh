#!/bin/bash
set -e

APP_NAME="vibe-guard-api"
NEW_IMAGE=$1
DISCORD_WEBHOOK=$2
BACKUP_IMAGE="${APP_NAME}:stable-backup"

send_alert() {
    local MESSAGE=$1
    if [ -n "$DISCORD_WEBHOOK" ]; then
        curl -s -H "Content-Type: application/json" \
             -d "{\"content\": \"$MESSAGE\"}" \
             "$DISCORD_WEBHOOK" > /dev/null || true
    fi
}

echo "1. Snapshotting current container image..."
if docker inspect $APP_NAME > /dev/null 2>&1; then
    CURRENT_IMAGE=$(docker inspect --format='{{.Config.Image}}' $APP_NAME)
    docker tag "$CURRENT_IMAGE" "$BACKUP_IMAGE" || true
fi

echo "2. Deploying new image: $NEW_IMAGE"
docker stop $APP_NAME > /dev/null 2>&1 || true
docker rm $APP_NAME > /dev/null 2>&1 || true
docker run -d --name $APP_NAME -p 8000:8000 --restart unless-stopped "$NEW_IMAGE"

echo "3. Running post-deploy health verification..."
HEALTHY=false
for i in {1..5}; do
    sleep 3
    STATUS=$(curl -s -o /dev/null -w "%{http_code}" http://localhost:8000/health || echo "000")
    if [ "$STATUS" -eq 200 ]; then
        HEALTHY=true
        break
    fi
    echo "Attempt $i/5 returned HTTP $STATUS. Retrying..."
done

if [ "$HEALTHY" = true ]; then
    echo "SUCCESS: Deployment verified healthy."
    send_alert " **Deployment Succeeded:** \`$NEW_IMAGE\` passed all security gates and health checks."
    exit 0
else
    echo "CRITICAL: Health check failed! Triggering automatic rollback..."
    docker stop $APP_NAME > /dev/null 2>&1 || true
    docker rm $APP_NAME > /dev/null 2>&1 || true

    if docker image inspect "$BACKUP_IMAGE" > /dev/null 2>&1; then
        docker run -d --name $APP_NAME -p 8000:8000 --restart unless-stopped "$BACKUP_IMAGE"
        echo "ROLLBACK COMPLETE: Restored $BACKUP_IMAGE."
        send_alert " **Auto-Rollback Triggered:** \`$NEW_IMAGE\` failed health checks. Reverted production to \`$BACKUP_IMAGE\`."
    else
        echo "ERROR: No backup image found to roll back to."
        send_alert " **Critical Failure:** \`$NEW_IMAGE\` failed health checks and no backup image exists."
    fi
    exit 1
fi