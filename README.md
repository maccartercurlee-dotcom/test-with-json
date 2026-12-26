# 🩺 Рабочая станция врача УЗД (v10.6.1) + VPN (3x-ui) + AI-Чат на Caddy

Комплексный стек для развёртывания на одном Linux VPS под управлением **Caddy**:
1. **VPN-связка (`caddy`)** — 3x-ui + VLESS XHTTP Reality + Hysteria2 + Certbot (автопродление SSL) + команда `panel`.
2. **Рабочая станция врача УЗД (`caddywork`)** — FastAPI + Uvicorn (**39+ экспертных протоколов**, авторасчёты, визуальный редактор, экспорт в **DOCX / PDF**, ИИ-ассистент BYOK, синхронизация с Google Диском) на основном домене (`/`).
3. **Личный AI-Чат + безлимитный поиск (`aichat-deploy-caddy`)** — веб-интерфейс чата по пути (например, `/chat/`) с автоматической установкой **SearXNG (Docker)** и защищёнными прокси для **Exa** и **Serper**.

---

## ⚡ Быстрая установка на VPS (строго по очереди)

> Скрипты можно запускать как на чистый VPS, так и поверх старой установки с Nginx — первый скрипт сам отключит Nginx и предложит сохранить базу 3x-ui и SSL-сертификаты.

### Шаг 1. VPN + SSL + Caddy (`caddy`)
Дождитесь завершения, сохраните логин/пароль и ссылки подписок:

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/maccartercurlee-dotcom/test-with-json/main/caddy)
```

Скрипт автоматически:
* Отключит IPv6 и старый Nginx, установит **Caddy** и **Certbot** (с `deploy-hook` для автоперезапуска Caddy и 3x-ui при продлении сертификата).
* Настроит **3x-ui** (VLESS XHTTP Reality + Hysteria2 на порту 443 TCP/UDP).
* Создаст системную команду **`panel`** — выводит полный HTTPS-адрес панели 3x-ui в любой момент.

---

### Шаг 2. Рабочая станция УЗД (`caddywork`)
Скрипт сам скачает свежий архив `v10.6.1` из релизов GitHub (если на сервере его ещё нет):

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/maccartercurlee-dotcom/test-with-json/main/caddywork)
```

Скрипт автоматически:
1. Определит основной домен из `/etc/caddy/Caddyfile`.
2. Скачает архив из релиза [`v10`](https://github.com/maccartercurlee-dotcom/test-with-json/releases/tag/v10) в `/opt` (или подхватит локальный ZIP / уже установленную станцию в `/opt/uzd_web`).
3. Развернёт Python `venv`, кириллические шрифты PDF, проверит загрузку всех **39+ протоколов** и запустит сервис `uzd-web` на `127.0.0.1:8010`.
4. Аккуратно заменит заглушку `/` в `Caddyfile` на прокси к станции (с бэкапом в `/root/caddy_backups/`), не затрагивая 3x-ui и подписки.

---

### Шаг 3. AI-Чат + SearXNG (`aichat-deploy-caddy`)
Установите постоянную команду `aichat-deploy` и запустите её (архив чата также скачается автоматически из релиза `v10`):

```bash
curl -fsSL -o /usr/local/bin/aichat-deploy https://raw.githubusercontent.com/maccartercurlee-dotcom/test-with-json/main/aichat-deploy-caddy && chmod +x /usr/local/bin/aichat-deploy
aichat-deploy
```

В меню выберите **`[1]`** *(«На ОСНОВНОЙ домен по пути»)* и укажите путь (по умолчанию `chat`). Скрипт сам:
* Установит **Docker** (если нет) и поднимет контейнер **SearXNG** на `127.0.0.1:8888`.
* Сгенерирует и сохранит токен доступа в `/opt/searxng/token.txt`.
* Пропишет в `/etc/caddy/Caddyfile` маршруты для чата (`/chat/`), защищённого поиска (`./searxng` с проверкой `X-Search-Token`) и прокси для **Exa** (`./api/exa`) и **Serper** (`./api/serper`).

Полезные флаги `aichat-deploy`:
* `aichat-deploy` — обновление интерфейса из нового `*ai-chat*.zip` без изменения `Caddyfile`.
* `aichat-deploy --reconfig` — смена пути или домена.
* `aichat-deploy --no-search` — установка без Docker/SearXNG.
* `aichat-deploy /путь/к/файлу.zip` — установка из конкретного архива.

> **Совет:** если в будущем вы повторно запустите 1-й скрипт `caddy` (он перезаписывает `Caddyfile`), просто запустите следом `caddywork` (нажмите Enter) и `aichat-deploy --reconfig` — вся связка восстановится за несколько секунд.

---

## 🔒 Приватность и 152-ФЗ

* **Zero-storage на сервере:** на VPS нет базы данных пациентов — данные не сохраняются на диск и не пишутся в access-логи; файлы `DOCX` и `PDF` формируются на лету и сразу удаляются.
* **Личные настройки только в браузере:** реквизиты клиники, ФИО врача, личный API-ключ ИИ (BYOK), промпт и настройки Google Apps Script хранятся исключительно в `localStorage` браузера врача.
* **Автоматическое обезличивание:** перед запросом к ИИ ФИО, даты рождения, телефоны, № карты и реквизиты клиники вырезаются, а при экспорте DOCX/PDF подставляются обратно локально.

---

## 🛠 Управление и диагностика на VPS

```bash
# Полный адрес панели 3x-ui
panel

# Токен доступа к поиску SearXNG
cat /opt/searxng/token.txt

# Проверка статуса всех сервисов
systemctl is-active x-ui caddy uzd-web

# Проверка API станции УЗД
curl -4 http://127.0.0.1:8010/api/health

# Проверка конфига и перезапуск Caddy
caddy validate --config /etc/caddy/Caddyfile && systemctl restart caddy

# Логи сервисов
journalctl -u uzd-web -f
journalctl -u x-ui -n 30 --no-pager

# Обновление станции УЗД из нового ZIP-архива (Caddy и домен не затрагиваются)
sudo bash /opt/uzd_web/update_vps.sh /opt/UZD_Clinic_Suite_2026-12-25_v10.6.1_WEB.zip /opt/uzd_web
```
