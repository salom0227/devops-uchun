#!/bin/bash
set -e

# ═══════════════════════════════════════════════════
# VPS Birinchi Marta Sozlash Skripti
# Ishlatish: bash server_setup.sh
# ═══════════════════════════════════════════════════

echo "🔧 Server sozlanmoqda..."

# Docker o'rnatish
apt-get update
apt-get install -y ca-certificates curl gnupg
install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | \
  gpg --dearmor -o /etc/apt/keyrings/docker.gpg
chmod a+r /etc/apt/keyrings/docker.gpg

echo "deb [arch=$(dpkg --print-architecture) \
  signed-by=/etc/apt/keyrings/docker.gpg] \
  https://download.docker.com/linux/ubuntu \
  $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | \
  tee /etc/apt/sources.list.d/docker.list > /dev/null

apt-get update
apt-get install -y docker-ce docker-ce-cli containerd.io \
  docker-buildx-plugin docker-compose-plugin

# Docker service ishga tushirish
systemctl enable docker
systemctl start docker

# Loyiha papkasi
mkdir -p /opt/reklama-backend
cd /opt/reklama-backend

echo ""
echo "✅ Server tayyor!"
echo ""
echo "Keyingi qadamlar:"
echo "1. Loyiha fayllarini /opt/reklama-backend/ ga ko'chiring"
echo "2. .env faylini yarating: cp .env.example .env && nano .env"
echo "3. nginx/active.conf ni yarating: cp nginx/blue.conf nginx/active.conf"
echo "4. Birinchi ishga tushirish: docker compose up -d"
echo "5. .active_color faylini yarating: echo blue > .active_color"
