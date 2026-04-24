#!/bin/bash
set -e

# ═══════════════════════════════════════════════════
# Rollback — oldingi versiyaga qaytish
# Ishlatish: bash rollback.sh
# ═══════════════════════════════════════════════════

PROJECT_DIR="/opt/reklama-backend"
ACTIVE_FILE="$PROJECT_DIR/.active_color"

cd $PROJECT_DIR

CURRENT=$(cat $ACTIVE_FILE 2>/dev/null || echo "blue")
ROLLBACK_TAG=$(cat $PROJECT_DIR/.rollback_tag 2>/dev/null || echo "latest")

if [ "$CURRENT" = "blue" ]; then
    PREV="green"
else
    PREV="blue"
fi

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "⏪ Rollback boshlandi"
echo "🔵 Joriy: $CURRENT → ⏪ Oldingi: $PREV"
echo "🏷️  Tag: $ROLLBACK_TAG"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

export $(grep -E "^GITHUB_OWNER=" .env | xargs)
export IMAGE_TAG=$ROLLBACK_TAG

# Oldingi container ni ishga tushirish
IMAGE_TAG=$ROLLBACK_TAG docker compose up -d --no-deps web_${PREV}

# Health check
echo "🩺 Health check..."
MAX=60
WAIT=0
until docker exec reklama_${PREV} curl -sf http://localhost:8000/api/ > /dev/null 2>&1; do
    if [ $WAIT -ge $MAX ]; then
        echo "❌ Rollback ham muvaffaqiyatsiz! Qo'lda tekshiring."
        docker logs reklama_${PREV} --tail 50
        exit 1
    fi
    sleep 5
    WAIT=$((WAIT + 5))
done

# Nginx switch
cp nginx/${PREV}.conf nginx/active.conf
docker exec reklama_nginx nginx -s reload

# Joriy (buzuq) ni to'xtatish
docker compose stop web_${CURRENT}

echo $PREV > $ACTIVE_FILE
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "✅ Rollback muvaffaqiyatli! Aktiv: $PREV"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
