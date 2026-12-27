# 🩺 Рабочая станция врача УЗД (v10.6.x) + VPN (3x-ui) + AI-Чат на Caddy

Комплексный стек для развёртывания на одном Linux VPS под управлением **Caddy**:
1. **VPN-связка — два варианта на выбор:**
   - **`caddy` (базовый, с Reality)** — 3x-ui + VLESS XHTTP Reality на `443/tcp` (с фоллбэком на локальный Caddy) + Hysteria2 + Certbot (автопродление SSL) + команда `panel`.
   - **`caddy443` (альтернативный, без Reality)** — **Caddy** напрямую на `443/tcp` (**TLS 1.3**, `h1 + h2`), а за ним на `127.0.0.1` работают **3x-ui (`VLESS + XHTTP stream-one` по `h2c` без Reality)**, панель, подписки, УЗД-станция и ИИ-чат + Hysteria2 на `443/udp` + расширенная команда `panel`.
2. **Рабочая станция врача УЗД (`caddywork`)** — FastAPI + Uvicorn (**39+ экспертных протоколов**, авторасчёты, визуальный редактор, экспорт в **DOCX / PDF**, ИИ-ассистент BYOK, синхронизация с Google Диском) на основном домене (`/`).
3. **Личный AI-Чат + безлимитный поиск (`aichat-deploy-caddy`)** — веб-интерфейс чата по пути (например, `/chat/`) с автоматической установкой **SearXNG (Docker)** и защищёнными прокси для **Exa** и **Serper**.

---

## ⚡ Быстрая установка на VPS (строго по очереди)

> Скрипты можно запускать как на чистый VPS, так и поверх старой установки с Nginx — первый скрипт сам отключит Nginx и предложит сохранить базу 3x-ui и SSL-сертификаты.

### Шаг 1. VPN + SSL + Caddy (выберите ОДИН из двух вариантов)

| Параметр | Вариант A: `caddy` (Reality) | Вариант B: `caddy443` (Caddy фронт, TLS 1.3) |
| :--- | :--- | :--- |
| **Кто на `443/tcp`** | Xray (Reality) → фоллбэк на Caddy (`127.0.0.1:40000`) | **Caddy** напрямую (`0.0.0.0:443`, `TLS 1.3`, `h1 + h2`) |
| **VLESS + XHTTP** | `Reality` на `443/tcp` | `TLS 1.3` через Caddy → локальный Xray `127.0.0.1:40001` (`stream-one`, `h2c`, `ALPN: h2`) |
| **Hysteria2** | `443/udp` | `443/udp` |
| **Совместимость с Шагом 2 и 3** | Полная (`caddywork` + `aichat-deploy`) | Полная (`caddywork` + `aichat-deploy`, без изменений) |
| **Когда выбрать** | Классическая маскировка Reality | Стабильная работа без багов Reality, чистый HTTPS-фронт на Caddy |

#### Вариант A — Классический с Reality (`caddy`)
Дождитесь завершения, сохраните логин/пароль и ссылки подписок:

```bash
bash <(curl -fsSL [https://raw.githubusercontent.com/maccartercurlee-dotcom/test-with-json/main/caddy](https://raw.githubusercontent.com/maccartercurlee-dotcom/test-with-json/main/caddy))
```

Скрипт автоматически:
- Отключит IPv6 и старый Nginx, установит **Caddy** и **Certbot** (с `deploy-hook` для автоперезапуска Caddy и 3x-ui при продлении сертификата).
- Настроит **3x-ui** (VLESS XHTTP Reality + Hysteria2 на порту 443 TCP/UDP).
- Создаст системную команду **`panel`** — выводит полный HTTPS-адрес панели 3x-ui в любой момент.

#### Вариант B — Для желающих без Reality: Caddy на `443` (`caddy443`)
Если нужен чистый фронтенд на Caddy (TLS 1.3) с **VLESS + XHTTP (`stream-one`)** позади Caddy вместо Reality:

```bash
bash <(curl -fsSL [https://raw.githubusercontent.com/maccartercurlee-dotcom/test-with-json/main/caddy443](https://raw.githubusercontent.com/maccartercurlee-dotcom/test-with-json/main/caddy443))
```

Скрипт автоматически:
- Отключит IPv6 и старый Nginx, поставит **Caddy** напрямую на `0.0.0.0:443` (`TLS 1.3 only`, `protocols h1 h2`; порт `:80` оставлен на `h1` для Certbot).
- Настроит **3x-ui** (включая `hosts` / `externalProxy` для 3x-ui v3.4–3.13+): инбаунд `VLESS-XHTTP-H2-TLS` (`stream-one`, `ALPN: h2`, уникальный путь `/x...`, без Reality) на `127.0.0.1:40001` за Caddy (`h2c`) + `Hysteria2` на `443/udp`.
- При повторном запуске с сохранением Caddy (`Y`) автоматически перенесёт уже установленные блоки УЗД-станции и ИИ-чата в новый `Caddyfile`.
- Создаст расширенную команду **`panel`** — выводит статусы сервисов, адрес панели, обычные и JSON-подписки, параметры XHTTP, адреса УЗД-станции, ИИ-чата и токен SearXNG.

---

### Шаг 2. Рабочая станция УЗД (`caddywork`)
Подходит для **обоих** вариантов Шага 1 (`caddy` и `caddy443`). Скрипт сам скачает свежий архив из релизов GitHub (если на сервере его ещё нет):

```bash
bash <(curl -fsSL [https://raw.githubusercontent.com/maccartercurlee-dotcom/test-with-json/main/caddywork](https://raw.githubusercontent.com/maccartercurlee-dotcom/test-with-json/main/caddywork))
```

Скрипт автоматически:
1. Определит основной домен из `/etc/caddy/Caddyfile`.
2. Скачает архив из релиза [`v10`](https://github.com/maccartercurlee-dotcom/test-with-json/releases/tag/v10) в `/opt` (или подхватит локальный ZIP / уже установленную станцию в `/opt/uzd_web`).
3. Развернёт Python `venv`, кириллические шрифты PDF, проверит загрузку всех **39+ протоколов** и запустит сервис `uzd-web` на `127.0.0.1:8010`.
4. Аккуратно заменит заглушку `/` в `Caddyfile` на прокси к станции (с бэкапом в `/root/caddy_backups/`), не затрагивая 3x-ui, XHTTP и подписки.

---

### Шаг 3. AI-Чат + SearXNG (`aichat-deploy-caddy`)
Подходит для **обоих** вариантов Шага 1 (`caddy` и `caddy443`). Установите постоянную команду `aichat-deploy` и запустите её (архив чата также скачается автоматически из релиза `v10`):

```bash
curl -fsSL -o /usr/local/bin/aichat-deploy [https://raw.githubusercontent.com/maccartercurlee-dotcom/test-with-json/main/aichat-deploy-caddy](https://raw.githubusercontent.com/maccartercurlee-dotcom/test-with-json/main/aichat-deploy-caddy) && chmod +x /usr/local/bin/aichat-deploy
aichat-deploy
```

В меню выберите **`[1]`** *(«На ОСНОВНОЙ домен по пути»)* и укажите путь (по умолчанию `chat`). Скрипт сам:
- Установит **Docker** (если нет) и поднимет контейнер **SearXNG** на `127.0.0.1:8888`.
- Сгенерирует и сохранит токен доступа в `/opt/searxng/token.txt`.
- Пропишет в `/etc/caddy/Caddyfile` маршруты для чата (`/chat/`), защищённого поиска (`./searxng` с проверкой `X-Search-Token`) и прокси для **Exa** (`./api/exa`) и **Serper** (`./api/serper`).

Полезные флаги `aichat-deploy`:
- `aichat-deploy` — обновление интерфейса из нового `*ai-chat*.zip` без изменения `Caddyfile`.
- `aichat-deploy --reconfig` — смена пути или домена.
- `aichat-deploy --no-search` — установка без Docker/SearXNG.
- `aichat-deploy /путь/к/файлу.zip` — установка из конкретного архива.

> **Совет:** если в будущем вы повторно запустите 1-й скрипт `caddy` (он перезаписывает `Caddyfile`), просто запустите следом `caddywork` (нажмите Enter) и `aichat-deploy --reconfig` — вся связка восстановится за несколько секунд. В `caddy443` при ответе `Y` на сохранение Caddy маршруты УЗД-станции и ИИ-чата переносятся автоматически.

---

## 🔒 Приватность и 152-ФЗ

- **Zero-storage на сервере:** на VPS нет базы данных пациентов — данные не сохраняются на диск и не пишутся в access-логи; файлы `DOCX` и `PDF` формируются на лету и сразу удаляются.
- **Личные настройки только в браузере:** реквизиты клиники, ФИО врача, личный API-ключ ИИ (BYOK), промпт и настройки Google Apps Script хранятся исключительно в `localStorage` браузера врача.
- **Автоматическое обезличивание:** перед запросом к ИИ ФИО, даты рождения, телефоны, № карты и реквизиты клиники вырезаются, а при экспорте DOCX/PDF подставляются обратно локально.

---

## 🛠 Управление и диагностика на VPS

```bash
# Адрес панели 3x-ui (в caddy443 также выводит подписки, статусы и токен SearXNG)
panel

# Токен доступа к поиску SearXNG
cat /opt/searxng/token.txt

# Проверка статуса всех сервисов
systemctl is-active x-ui caddy uzd-web

# Проверка API станции УЗД
curl -4 [http://127.0.0.1:8010/api/health](http://127.0.0.1:8010/api/health)

# Проверка конфига и перезапуск Caddy (при admin off использовать restart, а не reload)
caddy validate --config /etc/caddy/Caddyfile && systemctl restart caddy

# Логи сервисов
journalctl -u uzd-web -f
journalctl -u x-ui -n 30 --no-pager

# Обновление станции УЗД из нового ZIP-архива (Caddy и домен не затрагиваются)
sudo bash /opt/uzd_web/update_vps.sh /opt/UZD_Clinic_Suite_2026-12-25_v10.6.1_WEB.zip /opt/uzd_web
```
