#!/usr/bin/env bash
# FORMA — تثبيت السيرفر بأمر واحد (Ubuntu أو Oracle Linux)
#   curl -fsSL https://raw.githubusercontent.com/iballuwaymi3/forma/main/deploy/install.sh | sudo bash
set -euo pipefail

REPO="https://github.com/iballuwaymi3/forma.git"
DIR="/opt/forma"

say() { printf '\n\033[1;32m==> %s\033[0m\n' "$*"; }
die() { printf '\n\033[1;31mخطأ: %s\033[0m\n' "$*"; exit 1; }

[ "$(id -u)" -eq 0 ] || die "شغّل الأمر مع sudo"

# ── 1) نتأكد إن المنافذ 80 و443 فاضية (عشان ما نخرب موقع شغال) ──
if [ ! -d "$DIR/deploy" ] || ! docker compose -f "$DIR/deploy/docker-compose.yml" ps -q caddy >/dev/null 2>&1; then
  for p in 80 443; do
    if ss -ltnH "sport = :$p" 2>/dev/null | grep -q .; then
      echo
      echo "المنفذ $p مستخدم في هالسيرفر (غالباً موقع ثاني شغال عليه)."
      echo "ما كمّلت عشان ما أخرب الموقع. أرسل لـ Claude ناتج هذا الأمر:"
      echo "  sudo ss -ltnp | grep -E ':(80|443) '"
      exit 2
    fi
  done
fi

# ── 2) Docker + Git ──
if ! command -v docker >/dev/null 2>&1; then
  say "تثبيت Docker"
  if [ -f /etc/oracle-release ] || grep -qi "oracle" /etc/os-release; then
    dnf install -y dnf-utils
    dnf config-manager --add-repo https://download.docker.com/linux/centos/docker-ce.repo
    dnf install -y docker-ce docker-ce-cli containerd.io docker-compose-plugin
  else
    curl -fsSL https://get.docker.com | sh
  fi
  systemctl enable --now docker
fi
if ! command -v git >/dev/null 2>&1; then
  say "تثبيت Git"
  if command -v apt-get >/dev/null 2>&1; then apt-get update -y && apt-get install -y git; else dnf install -y git; fi
fi

# ── 3) الكود ──
if [ -d "$DIR/.git" ]; then
  say "تحديث الكود"
  git -C "$DIR" pull --ff-only
else
  say "تنزيل الكود"
  git clone --depth 1 "$REPO" "$DIR"
fi
cd "$DIR/deploy"

# ── 4) الإعدادات (أول مرة بس) ──
IP="$(curl -fsS https://api.ipify.org || curl -fsS https://ifconfig.me)"
[ -n "$IP" ] || die "ما قدرت أعرف IP السيرفر"
if [ ! -f .env ]; then
  say "إنشاء الإعدادات والمفاتيح السرية"
  DOMAIN="${IP//./-}.sslip.io"
  rnd() { set +o pipefail; tr -dc 'A-Za-z0-9' </dev/urandom | head -c "$1"; }
  LK_KEY="API$(rnd 12)"; LK_SECRET="$(rnd 40)"
  cat > .env <<EOF
DOMAIN=$DOMAIN
DB_PASSWORD=$(rnd 32)
JWT_SECRET=$(rnd 48)
PUBLIC_BASE_URL=https://$DOMAIN
LIVEKIT_URL=wss://lk.$DOMAIN
LIVEKIT_API_KEY=$LK_KEY
LIVEKIT_API_SECRET=$LK_SECRET
GEMINI_API_KEY=
EOF
  chmod 600 .env
  cat > livekit.yaml <<EOF
port: 7880
rtc:
  tcp_port: 7881
  udp_port: 7882
  use_external_ip: true
keys:
  $LK_KEY: $LK_SECRET
EOF
  chmod 600 livekit.yaml
fi
# shellcheck disable=SC1091
. ./.env

# ── 5) جدار الحماية داخل السيرفر ──
say "فتح المنافذ: 80 443 7881/tcp 7882/udp"
if command -v firewall-cmd >/dev/null 2>&1 && systemctl is-active --quiet firewalld; then
  for r in 80/tcp 443/tcp 7881/tcp 7882/udp; do firewall-cmd --permanent --add-port="$r" >/dev/null; done
  firewall-cmd --reload >/dev/null
elif command -v iptables >/dev/null 2>&1; then
  for r in "tcp 80" "tcp 443" "tcp 7881" "udp 7882"; do
    set -- $r
    iptables -C INPUT -p "$1" --dport "$2" -j ACCEPT 2>/dev/null || iptables -I INPUT 1 -p "$1" --dport "$2" -j ACCEPT
  done
  command -v netfilter-persistent >/dev/null 2>&1 && netfilter-persistent save >/dev/null 2>&1 || true
fi

# ── 6) التشغيل ──
say "بناء وتشغيل السيرفر (أول مرة ياخذ كم دقيقة)"
docker compose up -d --build

say "انتظار السيرفر"
for _ in $(seq 1 60); do
  if docker compose exec -T api python -c "import urllib.request;urllib.request.urlopen('http://localhost:8000/health')" >/dev/null 2>&1; then break; fi
  sleep 3
done

say "إضافة الحسابات والبيانات التجريبية"
docker compose exec -T api python -m app.seed

echo
echo "================================================================"
echo " FORMA شغّال ✅"
echo " API_URL = https://$DOMAIN"
echo " LiveKit = wss://lk.$DOMAIN"
echo
echo " مهم: افتح نفس المنافذ في Oracle Cloud:"
echo "  Networking > Virtual Cloud Networks > (الشبكة) > Security Lists > Default"
echo "  Add Ingress Rules من 0.0.0.0/0:  TCP 80, 443, 7881   و   UDP 7882"
echo
echo " أرسل لـ Claude سطر API_URL بس (لا ترسل كلمات المرور)."
echo "================================================================"
