#!/bin/bash
set -eo pipefail

# ==============================================================================
#  UZD CLINIC WEB STATION INSTALLER (v6.3, 23 протокола)
#  Полностью совместим с 1-м скриптом (3x-ui + VLESS XHTTP Reality + Hysteria2 + Nginx)
#  и также работает на любом чистом VPS с любым доменом.
#
#  Запуск на сервере (после 1-го скрипта или на чистом VPS):
#    bash <(curl -fsSL https://raw.githubusercontent.com/maccartercurlee-dotcom/test-with-json/main/install-uzd.sh)
#
#  Необязательные параметры:
#    --domain DOMAIN    Домен/субдомен для станции (автоопределяется из decoy-master.conf)
#    --zip PATH_OR_URL  Локальный путь к ZIP или прямая ссылка https://...
#    --port PORT        Локальный порт бэкенда FastAPI (по умолчанию: 8010)
#    --dir PATH         Папка установки (по умолчанию: /opt/uzd_web)
#    --service NAME     Имя systemd-сервиса (по умолчанию: uzd-web)
#    --workers N        Кол-во воркеров Uvicorn (по умолчанию: 2)
#    --yes              Неинтерактивный режим (использовать автовыбор)
# ==============================================================================

GREEN='\033[0;32m'; YELLOW='\033[1;33m'; RED='\033[0;31m'; CYAN='\033[0;36m'; NC='\033[0m'

# Укажите здесь прямую ссылку на ваш ZIP (например, из GitHub Releases или raw GitHub).
# Если оставить пустым — скрипт сам поищет ZIP в /opt, /root, текущей папке или спросит ссылку.
DEFAULT_ZIP_URL="https://raw.githubusercontent.com/maccartercurlee-dotcom/test-with-json/main/uzd_clinic_suite_universal_v6_3.zip"

APP_DIR="/opt/uzd_web"
SERVICE_NAME="uzd-web"
UZD_PORT="8010"
WORKERS="2"
TARGET_DOMAIN=""
ZIP_SOURCE=""
AUTO_YES=0
DECOY_CONF="/etc/nginx/conf.d/decoy-master.conf"

if [ "${EUID:-$(id -u)}" -ne 0 ]; then
    echo -e "${RED}Запустите скрипт от имени root (sudo bash $0)${NC}"
    exit 1
fi

while [ $# -gt 0 ]; do
    case "$1" in
        --domain)   TARGET_DOMAIN="${2:-}"; shift 2 ;;
        --zip)      ZIP_SOURCE="${2:-}"; shift 2 ;;
        --port)     UZD_PORT="${2:-8010}"; shift 2 ;;
        --dir)      APP_DIR="${2:-/opt/uzd_web}"; shift 2 ;;
        --service)  SERVICE_NAME="${2:-uzd-web}"; shift 2 ;;
        --workers)  WORKERS="${2:-2}"; shift 2 ;;
        --yes|-y)   AUTO_YES=1; shift ;;
        -h|--help)
            sed -n '4,20p' "$0"
            exit 0
            ;;
        *)
            echo -e "${RED}Неизвестный параметр: $1${NC}"
            exit 1
            ;;
    esac
done

export DEBIAN_FRONTEND=noninteractive
clear 2>/dev/null || true
echo -e "${GREEN}=== UZD CLINIC WEB STATION INSTALLER (23 протокола, v6.3) ===${NC}"
echo ""

# ============================================================
#  1. АВТООПРЕДЕЛЕНИЕ СХЕМЫ СЕРВЕРА (1-Й СКРИПТ ИЛИ ЧИСТЫЙ VPS)
# ============================================================
HAS_FIRST_SCRIPT=0
NGINX_INTERNAL_PORT="443"
AVAILABLE_DOMAINS=()

if [ -f "$DECOY_CONF" ]; then
    HAS_FIRST_SCRIPT=1
    echo -e "${CYAN}Обнаружена конфигурация 1-го скрипта: ${DECOY_CONF}${NC}"
    while IFS= read -r dom; do
        [ -n "$dom" ] && AVAILABLE_DOMAINS+=("$dom")
    done < <(python3 - "$DECOY_CONF" <<'PYDOM'
import re, sys
txt = open(sys.argv[1], encoding="utf-8", errors="ignore").read()
seen = []
for m in re.finditer(r"server_name\s+([^;]+);", txt):
    for tok in m.group(1).split():
        tok = tok.strip()
        if tok and tok != "_" and tok not in seen:
            seen.append(tok)
for d in seen:
    print(d)
PYDOM
)
fi

if [ "$HAS_FIRST_SCRIPT" -eq 1 ] && [ "${#AVAILABLE_DOMAINS[@]}" -gt 0 ]; then
    if [ -z "$TARGET_DOMAIN" ]; then
        if [ "${#AVAILABLE_DOMAINS[@]}" -eq 1 ] || [ "$AUTO_YES" -eq 1 ]; then
            TARGET_DOMAIN="${AVAILABLE_DOMAINS[0]}"
            echo -e "${GREEN}Выбран домен из 1-го скрипта: ${TARGET_DOMAIN}${NC}"
        else
            echo -e "${YELLOW}На какой домен из 1-го скрипта установить станцию УЗД?${NC}"
            i=1
            for d in "${AVAILABLE_DOMAINS[@]}"; do
                if [ "$i" -eq 1 ]; then
                    echo "  $i) $d  (основной домен — панель и подписки 3x-ui сохранятся)"
                else
                    echo "  $i) $d  (субдомен — отдельный сайт, decoy на основном домене не тронется)"
                fi
                i=$((i + 1))
            done
            read -rp "Выбор [1]: " DOM_CHOICE
            DOM_CHOICE=${DOM_CHOICE:-1}
            if ! [[ "$DOM_CHOICE" =~ ^[0-9]+$ ]] || [ "$DOM_CHOICE" -lt 1 ] || [ "$DOM_CHOICE" -gt "${#AVAILABLE_DOMAINS[@]}" ]; then
                echo -e "${RED}Некорректный выбор домена.${NC}"
                exit 1
            fi
            TARGET_DOMAIN="${AVAILABLE_DOMAINS[$((DOM_CHOICE - 1))]}"
        fi
    fi
else
    echo -e "${YELLOW}Конфиг 1-го скрипта (${DECOY_CONF}) не найден — режим обычного VPS.${NC}"
    if [ -z "$TARGET_DOMAIN" ]; then
        read -rp "Введите домен для станции (или Enter для работы по IP): " RAW_DOMAIN
        TARGET_DOMAIN=$(echo "$RAW_DOMAIN" | tr -cd 'a-zA-Z0-9.-' | sed 's/^\.*//;s/\.*$//')
    fi
fi

TARGET_DOMAIN=$(echo "$TARGET_DOMAIN" | tr -d '[:space:]' | sed 's|^https\?://||;s|/$||')
echo -e "${GREEN}Целевой домен:${NC} ${TARGET_DOMAIN:-по IP-адресу} | ${GREEN}Папка:${NC} ${APP_DIR} | ${GREEN}Порт:${NC} 127.0.0.1:${UZD_PORT}"
echo ""

# ============================================================
#  2. ПОИСК ИЛИ СКАЧИВАНИЕ ZIP-АРХИВА СТАНЦИИ
# ============================================================
echo -e "${YELLOW}[1/6] Поиск / загрузка архива станции УЗД...${NC}"

apt-get update -qq
apt-get install -y -qq python3 python3-venv python3-pip fonts-dejavu-core curl unzip

TMP_WORK="$(mktemp -d /tmp/uzd_install_XXXXXX)"
trap 'rm -rf "$TMP_WORK"' EXIT

LOCAL_ZIP=""

if [ -n "$ZIP_SOURCE" ]; then
    if [[ "$ZIP_SOURCE" =~ ^https?:// ]]; then
        echo "  Скачивание архива: $ZIP_SOURCE"
        curl -4 -fL --retry 3 --max-time 180 -o "$TMP_WORK/uzd.zip" "$ZIP_SOURCE"
        LOCAL_ZIP="$TMP_WORK/uzd.zip"
    elif [ -f "$ZIP_SOURCE" ]; then
        LOCAL_ZIP="$ZIP_SOURCE"
    else
        echo -e "${RED}Указанный файл не найден: $ZIP_SOURCE${NC}"
        exit 1
    fi
else
    # 1) Ищем уже загруженный ZIP локально
    for cand in \
        "/opt/uzd_clinic_suite_universal_v6_3.zip" \
        "/root/uzd_clinic_suite_universal_v6_3.zip" \
        "./uzd_clinic_suite_universal_v6_3.zip" \
        /opt/uzd_clinic_suite_*.zip \
        /root/uzd_clinic_suite_*.zip \
        /opt/uzd_web_*.zip \
        /root/uzd_web_*.zip; do
        if [ -f "$cand" ]; then
            LOCAL_ZIP="$cand"
            echo -e "  ${GREEN}Найден локальный архив: ${LOCAL_ZIP}${NC}"
            break
        fi
    done

    # 2) Пробуем скачать по DEFAULT_ZIP_URL (если не найден локально)
    if [ -z "$LOCAL_ZIP" ] && [ -n "$DEFAULT_ZIP_URL" ]; then
        echo "  Локальный ZIP не найден, пробуем скачать из GitHub:"
        echo "  $DEFAULT_ZIP_URL"
        if curl -4 -fL --retry 2 --max-time 180 -o "$TMP_WORK/uzd.zip" "$DEFAULT_ZIP_URL" 2>/dev/null; then
            if unzip -tqq "$TMP_WORK/uzd.zip" 2>/dev/null; then
                LOCAL_ZIP="$TMP_WORK/uzd.zip"
                echo -e "  ${GREEN}Архив успешно скачан из GitHub.${NC}"
            fi
        fi
    fi

    # 3) Если не удалось — спрашиваем путь или ссылку у пользователя
    if [ -z "$LOCAL_ZIP" ]; then
        if [ "$AUTO_YES" -eq 1 ]; then
            echo -e "${RED}ZIP-архив не найден. Загрузите uzd_clinic_suite_universal_v6_3.zip в /opt или передайте --zip URL${NC}"
            exit 1
        fi
        echo -e "${YELLOW}Архив не найден ни локально (/opt, /root), ни по DEFAULT_ZIP_URL.${NC}"
        read -rp "Укажите прямую ссылку (https://...) ИЛИ локальный путь к ZIP-архиву: " USER_ZIP
        if [[ "$USER_ZIP" =~ ^https?:// ]]; then
            curl -4 -fL --retry 3 --max-time 180 -o "$TMP_WORK/uzd.zip" "$USER_ZIP"
            LOCAL_ZIP="$TMP_WORK/uzd.zip"
        elif [ -f "$USER_ZIP" ]; then
            LOCAL_ZIP="$USER_ZIP"
        else
            echo -e "${RED}Не удалось получить архив: $USER_ZIP${NC}"
            exit 1
        fi
    fi
fi

# ============================================================
#  3. РАСПАКОВКА ВЕБ-СТАНЦИИ В APP_DIR
# ============================================================
echo -e "${YELLOW}[2/6] Распаковка веб-станции в ${APP_DIR}...${NC}"
unzip -q "$LOCAL_ZIP" -d "$TMP_WORK/unpacked"

SRC_WEB_DIR="$(dirname "$(find "$TMP_WORK/unpacked" -maxdepth 3 -name 'server.py' | head -n 1)")"
if [ -z "$SRC_WEB_DIR" ] || [ ! -f "$SRC_WEB_DIR/server.py" ]; then
    echo -e "${RED}ОШИБКА: внутри архива не найден server.py!${NC}"
    exit 1
fi

mkdir -p "$APP_DIR"
cp -rf "$SRC_WEB_DIR"/* "$APP_DIR/"
chmod -R a+rX "$APP_DIR/static"
chmod +x "$APP_DIR/install_vps.sh" "$APP_DIR/update_vps.sh" 2>/dev/null || true

# ============================================================
#  4. PYTHON VENV, ЗАВИСИМОСТИ И ПРОВЕРКА 23 ПРОТОКОЛОВ
# ============================================================
echo -e "${YELLOW}[3/6] Настройка Python venv и проверка всех 23 протоколов...${NC}"
if [ ! -d "$APP_DIR/venv" ]; then
    python3 -m venv "$APP_DIR/venv"
fi
"$APP_DIR/venv/bin/pip" install --upgrade pip -q
"$APP_DIR/venv/bin/pip" install -r "$APP_DIR/requirements.txt" -q

"$APP_DIR/venv/bin/python" -c "
import sys
sys.path.insert(0, '${APP_DIR}')
import web_engine, uzd_core
mods = web_engine.load_protocols()
fonts = uzd_core._register_cyrillic_pdf_fonts()
print(f'  -> Загружено протоколов: {len(mods)} | Шрифты PDF: {fonts}')
assert len(mods) == 23, f'Ожидалось 23 протокола, получено {len(mods)}'
assert fonts is not None, 'Кириллические TTF-шрифты не найдены!'
"

# ============================================================
#  5. SYSTEMD СЕРВИС (127.0.0.1:8010, IPv4-ONLY)
# ============================================================
echo -e "${YELLOW}[4/6] Запуск фонового сервиса ${SERVICE_NAME}.service...${NC}"
cat > "/etc/systemd/system/${SERVICE_NAME}.service" <<EOF
[Unit]
Description=UZD Clinic Web Station (${TARGET_DOMAIN:-universal}) - FastAPI/Uvicorn
After=network.target

[Service]
Type=simple
WorkingDirectory=${APP_DIR}
Environment="PYTHONUNBUFFERED=1"
Environment="UZD_DOMAIN=${TARGET_DOMAIN}"
ExecStart=${APP_DIR}/venv/bin/uvicorn server:app --host 127.0.0.1 --port ${UZD_PORT} --workers ${WORKERS} --proxy-headers --forwarded-allow-ips=127.0.0.1 --no-access-log
Restart=always
RestartSec=3
NoNewPrivileges=true
PrivateTmp=true

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable "${SERVICE_NAME}" >/dev/null 2>&1 || true
systemctl restart "${SERVICE_NAME}"

HEALTH_OK=0
for _ in 1 2 3 4 5 6; do
    if curl -4 -fsS --max-time 3 "http://127.0.0.1:${UZD_PORT}/api/health" >/dev/null 2>&1; then
        HEALTH_OK=1
        break
    fi
    sleep 1
done

if [ "$HEALTH_OK" -ne 1 ]; then
    echo -e "${RED}ОШИБКА: сервис ${SERVICE_NAME} не ответил на 127.0.0.1:${UZD_PORT}${NC}"
    journalctl -u "${SERVICE_NAME}" -n 30 --no-pager || true
    exit 1
fi
echo -e "  ${GREEN}Бэкенд работает: $(curl -4 -fsS "http://127.0.0.1:${UZD_PORT}/api/health")${NC}"

# ============================================================
#  6. ИНТЕГРАЦИЯ В NGINX (С ПОЛНЫМ СОХРАНЕНИЕМ 3x-ui / VLESS / HY2)
# ============================================================
echo -e "${YELLOW}[5/6] Подключение к Nginx...${NC}"

if [ "$HAS_FIRST_SCRIPT" -eq 1 ]; then
    mkdir -p /root/nginx_backups
    BACKUP_FILE="/root/nginx_backups/decoy-master.conf.bak-$(date +%F-%H-%M-%S)"
    cp "$DECOY_CONF" "$BACKUP_FILE"

    NGINX_INTERNAL_PORT=$(python3 - "$DECOY_CONF" "$TARGET_DOMAIN" "$APP_DIR" "$UZD_PORT" <<'PYPATCH'
import re, sys

conf_path, target_domain, app_dir, uzd_port = sys.argv[1:5]
src = open(conf_path, encoding="utf-8").read()

# Разбиваем конфиг на блоки server { ... } с точным подсчётом скобок
def find_server_blocks(text):
    blocks = []
    i = 0
    n = len(text)
    while i < n:
        m = re.search(r'\bserver\s*\{', text[i:])
        if not m:
            break
        start = i + m.start()
        brace_open = i + m.end() - 1
        depth = 0
        j = brace_open
        while j < n:
            ch = text[j]
            if ch == '#':
                nl = text.find('\n', j)
                j = n if nl == -1 else nl + 1
                continue
            if ch == '{':
                depth += 1
            elif ch == '}':
                depth -= 1
                if depth == 0:
                    blocks.append((start, j + 1))
                    i = j + 1
                    break
            j += 1
        else:
            break
    return blocks

uzd_block = f"""    # >>> UZD_WEB_STATION >>>
    client_max_body_size 6m;
    location /static/ {{
        alias {app_dir}/static/;
        expires 1h;
        add_header Cache-Control "public, max-age=3600";
        add_header X-Content-Type-Options "nosniff" always;
    }}
    location / {{
        proxy_pass http://127.0.0.1:{uzd_port};
        proxy_http_version 1.1;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_connect_timeout 15s;
        proxy_send_timeout 180s;
        proxy_read_timeout 180s;
        proxy_buffering off;
    }}
    # <<< UZD_WEB_STATION <<<"""

blocks = find_server_blocks(src)
patched_port = None
out_parts = []
last_pos = 0

for s_idx, e_idx in blocks:
    blk = src[s_idx:e_idx]
    m_sn = re.search(r'server_name\s+([^;]+);', blk)
    if not m_sn:
        continue
    names = [x.strip() for x in m_sn.group(1).split()]
    if target_domain not in names:
        continue

    # Определяем порт listen (40000 при VLESS Reality или 443 без VLESS)
    m_port = re.search(r'listen\s+(?:127\.0\.0\.1:)?(\d+)', blk)
    if m_port:
        patched_port = m_port.group(1)

    new_blk = blk
    # 1) Если ранее уже был вставлен наш блок — заменяем его (идемпотентность!)
    if "# >>> UZD_WEB_STATION >>>" in new_blk:
        new_blk = re.sub(
            r'[ \t]*# >>> UZD_WEB_STATION >>>[\s\S]*?# <<< UZD_WEB_STATION <<<',
            uzd_block,
            new_blk,
            count=1,
        )
    # 2) Иначе заменяем стандартный decoy `location / { root /var/www/...; index index.html; }`
    elif re.search(r'[ \t]*location\s+/\s*\{[^}]*root\s+/var/www/[^}]*\}', new_blk):
        new_blk = re.sub(
            r'[ \t]*location\s+/\s*\{[^}]*root\s+/var/www/[^}]*\}',
            uzd_block,
            new_blk,
            count=1,
        )
    # 3) Резерв: заменяем любой `location / { ... }`
    elif re.search(r'[ \t]*location\s+/\s*\{[^}]*\}', new_blk):
        new_blk = re.sub(
            r'[ \t]*location\s+/\s*\{[^}]*\}',
            uzd_block,
            new_blk,
            count=1,
        )
    else:
        # Вставляем перед закрывающей скобкой блока server
        new_blk = new_blk[:-1] + "\n" + uzd_block + "\n}"

    out_parts.append(src[last_pos:s_idx])
    out_parts.append(new_blk)
    last_pos = e_idx

if patched_port is None:
    sys.stderr.write(f"ERROR: server_name {target_domain} не найден в {conf_path}\n")
    sys.exit(2)

out_parts.append(src[last_pos:])
with open(conf_path, "w", encoding="utf-8") as f:
    f.write("".join(out_parts))

print(patched_port)
PYPATCH
)

    if ! nginx -t; then
        echo -e "${RED}ОШИБКА в Nginx после патча — откатываем конфиг из бэкапа ${BACKUP_FILE}!${NC}"
        cp "$BACKUP_FILE" "$DECOY_CONF"
        nginx -t && systemctl reload nginx || true
        exit 1
    fi
    systemctl reload nginx
    echo -e "  ${GREEN}Nginx обновлён без простоя 3x-ui/VLESS/Hysteria2 (бэкап: ${BACKUP_FILE}).${NC}"

else
    # Обычный чистый VPS без 1-го скрипта
    apt-get install -y -qq nginx certbot python3-certbot-nginx || true
    IPV6_DISABLED="$(cat /proc/sys/net/ipv6/conf/all/disable_ipv6 2>/dev/null || echo 0)"
    LISTEN_V6=""
    [ "$IPV6_DISABLED" != "1" ] && LISTEN_V6="    listen [::]:80;"
    SRV_NAME="${TARGET_DOMAIN:-_}"
    CONF_SLUG="${TARGET_DOMAIN:-$SERVICE_NAME}"
    CONF_SLUG="$(echo "$CONF_SLUG" | tr -cd 'A-Za-z0-9._-')"
    NGINX_CONF="/etc/nginx/conf.d/${CONF_SLUG}.conf"

    cat > "$NGINX_CONF" <<EOF
server {
    listen 80;
${LISTEN_V6}
    server_name ${SRV_NAME};
    access_log off;
    server_tokens off;
    client_max_body_size 6m;

    gzip on;
    gzip_types text/plain text/css application/javascript application/json;
    gzip_min_length 512;

    location /static/ {
        alias ${APP_DIR}/static/;
        expires 1h;
        add_header Cache-Control "public, max-age=3600";
        add_header X-Content-Type-Options "nosniff" always;
    }

    location / {
        proxy_pass http://127.0.0.1:${UZD_PORT};
        proxy_http_version 1.1;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
        proxy_connect_timeout 15s;
        proxy_send_timeout 180s;
        proxy_read_timeout 180s;
        proxy_buffering off;
    }
}
EOF
    if [ "$SRV_NAME" = "_" ] && [ -L /etc/nginx/sites-enabled/default ]; then
        rm -f /etc/nginx/sites-enabled/default
    fi
    nginx -t
    systemctl enable nginx >/dev/null 2>&1 || true
    systemctl reload nginx || systemctl restart nginx

    if [ -n "$TARGET_DOMAIN" ] && [ "$TARGET_DOMAIN" != "_" ]; then
        certbot --nginx -d "$TARGET_DOMAIN" --non-interactive --agree-tos \
            --register-unsafely-without-email --redirect || \
            echo -e "${YELLOW}Certbot не выпустил SSL сейчас (проверьте DNS A-запись). Повторите позже: certbot --nginx -d ${TARGET_DOMAIN}${NC}"
    fi
fi

# ============================================================
#  7. ФИНАЛЬНАЯ ПРОВЕРКА
# ============================================================
echo ""
echo -e "${YELLOW}[6/6] Проверка работы станции и сохранности 3x-ui...${NC}"
echo "  1) Локальный бэкенд UZD:"
curl -4 -fsS --max-time 5 "http://127.0.0.1:${UZD_PORT}/api/health" && echo "" || true

if [ "$HAS_FIRST_SCRIPT" -eq 1 ] && [ -n "$TARGET_DOMAIN" ]; then
    echo "  2) Через Nginx (127.0.0.1:${NGINX_INTERNAL_PORT}, Host: ${TARGET_DOMAIN}):"
    curl -4 -ik --max-time 5 "https://127.0.0.1:${NGINX_INTERNAL_PORT}/api/health" -H "Host: ${TARGET_DOMAIN}" 2>&1 | head -n 6 || true
    echo "  3) Снаружи (https://${TARGET_DOMAIN}/api/health):"
    curl -4 -ik --max-time 5 "https://${TARGET_DOMAIN}/api/health" 2>&1 | head -n 6 || true
    echo "  4) Статус 3x-ui (VPN не затронут):"
    systemctl is-active x-ui 2>/dev/null || true
fi

echo ""
echo -e "${GREEN}=== ГОТОВО! ВЕБ-СТАНЦИЯ УЗД (23 ПРОТОКОЛА) УСТАНОВЛЕНА ===${NC}"
if [ -n "$TARGET_DOMAIN" ] && [ "$TARGET_DOMAIN" != "_" ]; then
    echo -e "  Сайт станции:  ${CYAN}https://${TARGET_DOMAIN}${NC}  (нажмите Ctrl+F5 в браузере)"
else
    PUB_IP="$(curl -4 -fsS --max-time 3 https://api.ipify.org 2>/dev/null || echo 'IP_СЕРВЕРА')"
    echo -e "  Сайт станции:  ${CYAN}http://${PUB_IP}${NC}"
fi
echo "  Сервис:        systemctl status ${SERVICE_NAME}"
echo "  Логи:          journalctl -u ${SERVICE_NAME} -f"
if [ "$HAS_FIRST_SCRIPT" -eq 1 ]; then
    echo -e "  ${YELLOW}Совет:${NC} если позже перезапустите 1-й скрипт VPN (он перезапишет Nginx),"
    echo "         просто запустите этот 2-й скрипт повторно — всё восстановится за 5 секунд."
fi
