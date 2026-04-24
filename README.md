# 🚀 Reklama Backend — To'liq DevOps Qo'llanma

## 📁 Loyiha tuzilmasi

```
marketing_back/
├── .github/
│   └── workflows/
│       └── cicd.yml          # GitHub Actions CI/CD
├── nginx/
│   ├── blue.conf             # Blue upstream config
│   ├── green.conf            # Green upstream config
│   └── active.conf           # Joriy aktiv (deploy.sh yaratadi)
├── monitoring/
│   ├── prometheus.yml        # Prometheus config
│   ├── loki.yml              # Loki (log) config
│   ├── promtail.yml          # Promtail (log yig'uvchi)
│   └── grafana/
│       └── datasources/
│           └── datasources.yml
├── Dockerfile                # Multi-stage build
├── docker-compose.yml        # Barcha servislar
├── deploy.sh                 # Blue-Green deploy skript
├── rollback.sh               # Rollback skript
├── server_setup.sh           # VPS birinchi sozlash
├── .env.example              # ENV namuna
└── README.md                 # Shu fayl
```

---

## ⚙️ Monitoring bor va yo'q variant

### Monitoring BILAN ishlatish (tavsiya)
`docker-compose.yml` — barcha servislar ishga tushadi:
- Django Blue + Green
- PostgreSQL
- Nginx
- Prometheus + Grafana + Loki + Promtail + Node Exporter

### Monitoring SIZ ishlatish
`docker-compose.yml` dan quyidagi servislarni o'chiring yoki kommentga oling:
```yaml
# prometheus:
# grafana:
# loki:
# promtail:
# node_exporter:
```
Va volumes dan ham oling:
```yaml
# prometheus_data:
# grafana_data:
# loki_data:
```

---

## 🔑 GitHub Secrets — qo'shish kerak

GitHub → Repository → Settings → Secrets and variables → Actions

| Secret nomi | Qiymat | Izoh |
|-------------|--------|------|
| `VPS_HOST` | `88.88.150.151` | Server IP |
| `VPS_USER` | `root` | SSH user |
| `VPS_SSH_KEY` | `-----BEGIN OPENSSH...` | SSH private key |
| `VPS_PORT` | `22` | SSH port |
| `TELEGRAM_BOT_TOKEN` | `123456:ABC...` | Bot token |
| `TELEGRAM_CHAT_ID` | `-100123456` | Chat yoki kanal ID |

---

## 🖥️ VPS — Birinchi Marta Sozlash

### 1. VPS ga SSH orqali ulaning
```bash
ssh root@88.88.150.151
```

### 2. Docker o'rnatish
```bash
bash server_setup.sh
```

### 3. Loyihani VPS ga yuklash
Lokal kompyuterdan:
```bash
scp -r /path/to/marketing_back root@88.88.150.151:/opt/reklama-backend/
```

### 4. VPS da sozlash
```bash
cd /opt/reklama-backend

# .env yaratish
cp .env.example .env
nano .env    # o'z qiymatlaringizni kiriting

# Nginx aktiv config
cp nginx/blue.conf nginx/active.conf

# Birinchi aktiv rang
echo "blue" > .active_color

# Skriptlarga ruxsat
chmod +x deploy.sh rollback.sh server_setup.sh
```

### 5. Birinchi ishga tushirish
```bash
docker compose up -d
```

### 6. Tekshirish
```bash
# Barcha konteynerlar ishlayaptimi?
docker compose ps

# Loglar
docker compose logs -f web_blue

# API javob berayaptimi?
curl http://localhost/api/
```

---

## 🔄 CI/CD Pipeline qanday ishlaydi

```
git push origin main
        │
        ▼
┌─────────────────┐
│   1. TEST       │  ← PostgreSQL bilan to'liq test
│   pytest + lint │
└────────┬────────┘
         │ ✅
         ▼
┌─────────────────┐
│   2. BUILD      │  ← Docker image yasaladi
│   GHCR ga push  │  ← ghcr.io/salom0227/reklama-backend:sha-xxx
└────────┬────────┘
         │ ✅
         ▼
┌──────────────────────────────────────┐
│   3. BLUE-GREEN DEPLOY               │
│                                      │
│   Joriy: BLUE  →  Yangi: GREEN       │
│   1. GREEN container ko'tariladi     │
│   2. Health check (90 sekund)        │
│   3. Nginx: BLUE → GREEN switch      │  ← 0 downtime!
│   4. BLUE to'xtatiladi               │
└────────┬─────────────────────────────┘
         │
         ▼
┌─────────────────┐
│  4. TELEGRAM    │  ← ✅ yoki ❌ xabar
└─────────────────┘
```

---

## ⏪ Rollback

### GitHub Actions orqali (tavsiya):
1. GitHub → Actions → "CI/CD — Blue-Green Deploy"
2. "Run workflow" tugmasi
3. Action: `rollback` tanlang
4. "Run workflow" bosing

### VPS da qo'lda:
```bash
cd /opt/reklama-backend
bash rollback.sh
```

---

## 📊 Monitoring

### Grafana
- URL: `http://88.88.150.151:3000`
- Login: `admin`
- Parol: `.env` dagi `GRAFANA_PASSWORD`

### Prometheus
- URL: `http://88.88.150.151:9090`

### Ko'rsatkichlar:
- CPU, RAM, Disk (Node Exporter)
- Django so'rovlari (Prometheus)
- Loglar (Loki + Promtail)

---

## 🛠️ Foydali buyruqlar

```bash
# Barcha konteyner holati
docker compose ps

# Loglarni ko'rish
docker compose logs -f web_blue
docker compose logs -f web_green
docker compose logs -f nginx

# Konteynerga kirish
docker exec -it reklama_blue bash

# Qo'lda deploy (tag bilan)
bash deploy.sh sha-abc1234

# Rollback
bash rollback.sh

# Barcha to'xtatish
docker compose down

# Barcha o'chirish (ehtiyotkor bo'ling!)
docker compose down -v
```

---

## ❗ Muhim eslatmalar

1. `.env` faylni hech qachon GitHuba pushlang — `.gitignore` da bo'lishi shart
2. `GITHUB_OWNER=salom0227` — `.env` da bo'lishi kerak
3. Birinchi deployda `docker compose up -d` qo'lda ishlatiladi, keyingisi avtomatik
4. Grafana parolini kuchli qiling
5. VPS da `ufw` (firewall) sozlang: faqat 22, 80, 443 portlar ochiq bo'lsin

```bash
ufw allow 22
ufw allow 80
ufw allow 443
ufw enable
```
