#!/bin/bash
set -e

# ═══════════════════════════════════════════════════
# Blue-Green Zero Downtime Deploy
# Ishlatish: bash deploy.sh <image_tag>
# ═══════════════════════════════════════════════════

IMAGE_TAG=${1:-latest}
PROJECT_DIR="/opt/reklama-backend"
ACTIVE_FILE="$PROJECT_DIR/.active_color"

cd $PROJECT_DIR

# Joriy aktiv rangni aniqlash
CURRENT=$(cat $ACTIVE_FILE 2>/dev/null || echo "blue")
if [ "$CURRENT" = "blue" ]; then
    NEW="green"
else
    NEW="blue"
fi

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🚀 Deploy: $IMAGE_TAG"
echo "🔵 Joriy aktiv: $CURRENT"
echo "🟢 Yangi: $NEW"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# .env dan GITHUB_OWNER olish
export $(grep -E "^GITHUB_OWNER=" .env | xargs)
export IMAGE_TAG=$IMAGE_TAG

# Yangi image yuklab olish
echo "📥 Image yuklanmoqda..."
docker pull ghcr.io/${GITHUB_OWNER}/reklama-backend:${IMAGE_TAG}

# Rollback uchun joriy tag ni saqlash
PREV_TAG=$(cat $PROJECT_DIR/.active_tag 2>/dev/null || echo "latest")
echo $PREV_TAG > $PROJECT_DIR/.rollback_tag
echo $IMAGE_TAG > $PROJECT_DIR/.active_tag

# Migrate (faqat bir marta)
echo "🔄 Database migrate..."
docker compose run --rm web_${NEW} python manage.py migrate --noinput
docker compose run --rm web_${NEW} python manage.py collectstatic --noinput

# Yangi container ishga tushirish
echo "⚡ $NEW container ishga tushmoqda..."
IMAGE_TAG=$IMAGE_TAG docker compose up -d --no-deps web_${NEW}

# Health check — tayyor bo'lgunicha kutish
echo "🩺 Health check..."
MAX=90
WAIT=0
until docker exec reklama_${NEW} curl -sf http://localhost:8000/api/ > /dev/null 2>&1; do
    if [ $WAIT -ge $MAX ]; then
        echo "❌ Health check failed! Container loglar:"
        docker logs reklama_${NEW} --tail 50
        docker compose stop web_${NEW}
        echo "⏪ Eski container ($CURRENT) ishlayapti, rollback shart emas"
        exit 1
    fi
    echo "   ⏳ $WAIT/$MAX sekund..."
    sleep 5
    WAIT=$((WAIT + 5))
done

echo "✅ $NEW container sog'lom!"

# Nginx ni yangi containerga switch (0 downtime)
echo "🔀 Nginx switch: $CURRENT → $NEW"
cp nginx/${NEW}.conf nginx/active.conf
docker exec reklama_nginx nginx -s reload

# Eski containerni to'xtatish
echo "🛑 Eski $CURRENT to'xtatilmoqda..."
docker compose stop web_${CURRENT}

# Aktiv rangni yangilash
echo $NEW > $ACTIVE_FILE

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "✅ Deploy muvaffaqiyatli!"
echo "✅ Aktiv: $NEW | Tag: $IMAGE_TAG"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
