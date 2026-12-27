# 🩺 Рабочая станция врача УЗД + VPN (3x-ui) + AI-Чат на Caddy

Комплексный стек для развёртывания на одном Linux VPS под управлением **Caddy**:
- **VPN + SSL** — 3x-ui (`VLESS XHTTP` + `Hysteria2`) и автопродление сертификатов Certbot.
- **Станция врача УЗД** — FastAPI + Uvicorn (**39+ протоколов**, авторасчёты, DOCX/PDF, ИИ-ассистент BYOK, Google Диск) на `/`.
- **Личный AI-Чат + поиск** — веб-чат на `/chat/` с локальным **SearXNG (Docker)** и прокси для **Exa / Serper**.

---

## ⚡ Быстрая установка (строго по очереди)

> Подходит и для чистого VPS, и поверх старой установки с Nginx — первый скрипт сам отключит Nginx и предложит сохранить базу 3x-ui и сертификаты.

### Шаг 1. VPN + SSL + Caddy *(выберите один вариант)*

#### Вариант A — Классический с Reality (`caddy`)
Xray (Reality) принимает `443/tcp` и пробрасывает веб-трафик на локальный Caddy.

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/maccartercurlee-dotcom/test-with-json/main/caddy)
```

#### Вариант B — Без Reality: Caddy на `443` (`caddy443`)
**Caddy** стоит напрямую на `443/tcp` (TLS 1.3), а `VLESS + XHTTP (stream-one)` работает за ним на `127.0.0.1:40001`. Стабильнее при проблемах с Reality, плюс расширенная команда `panel`.

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/maccartercurlee-dotcom/test-with-json/main/caddy443)
```

<details>
<summary>Сравнение вариантов A и B (нажмите, чтобы развернуть)</summary>

| Параметр | `caddy` (Reality) | `caddy443` (TLS 1.3 за Caddy) |
| :--- | :--- | :--- |
| **Фронт на `443/tcp`** | Xray Reality → Caddy (`:40000`) | **Caddy** (`0.0.0.0:443`, TLS 1.3, `h1 + h2`) |
| **VLESS + XHTTP** | Reality на `443/tcp` | `stream-one` на `127.0.0.1:40001` (`h2c`, `ALPN: h2`) |
| **Hysteria2** | `443/udp` | `443/udp` |
| **Команда `panel`** | Адрес панели 3x-ui | Панель, подписки, статусы, XHTTP, токен SearXNG |
| **Шаг 2 и Шаг 3** | Полная совместимость | Полная совместимость (без изменений) |

</details>

---

### Шаг 2. Рабочая станция врача УЗД (`caddywork`)
Подходит для **обоих** вариантов Шага 1. Архив станции скачается из релизов GitHub автоматически.

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/maccartercurlee-dotcom/test-with-json/main/caddywork)
```

---

### Шаг 3. AI-Чат + SearXNG (`aichat-deploy`)
Подходит для **обоих** вариантов Шага 1. В меню выберите **`[1]`** *(«На ОСНОВНОЙ домен по пути»)* и нажмите Enter (путь по умолчанию `chat`).

```bash
curl -fsSL -o /usr/local/bin/aichat-deploy https://raw.githubusercontent.com/maccartercurlee-dotcom/test-with-json/main/aichat-deploy-caddy && chmod +x /usr/local/bin/aichat-deploy
aichat-deploy
```

<details>
<summary>Полезные флаги aichat-deploy</summary>

- `aichat-deploy` — обновить интерфейс из нового `*ai-chat*.zip` без правки `Caddyfile`.
- `aichat-deploy --reconfig` — сменить путь или домен.
- `aichat-deploy --no-search` — установка без Docker и SearXNG.
- `aichat-deploy /путь/к/файлу.zip` — установка из локального архива.

</details>

---

## 🛠 Управление и диагностика

Показать адреса панели, подписок и токен SearXNG:

```bash
panel
```

Показать токен SearXNG отдельно:

```bash
cat /opt/searxng/token.txt
```

Проверить статус всех сервисов:

```bash
systemctl is-active x-ui caddy uzd-web
```

Проверить API станции УЗД:

```bash
curl -4 http://127.0.0.1:8010/api/health
```

Проверить конфиг и перезапустить Caddy *(при `admin off` использовать `restart`, не `reload`)*:

```bash
caddy validate --config /etc/caddy/Caddyfile && systemctl restart caddy
```

Посмотреть логи:

```bash
journalctl -u uzd-web -f
```

```bash
journalctl -u x-ui -n 30 --no-pager
```

Обновить станцию УЗД из нового ZIP-архива *(Caddy и домен не затрагиваются)*:

```bash
sudo bash /opt/uzd_web/update_vps.sh /opt/UZD_Clinic_Suite_2026-12-25_v10.6.1_WEB.zip /opt/uzd_web
```

---

## 🔒 Приватность и 152-ФЗ

- **Zero-storage на сервере:** на VPS нет базы пациентов; DOCX и PDF собираются на лету и сразу удаляются.
- **Настройки только в браузере:** реквизиты клиники, ФИО врача, API-ключ ИИ (BYOK) и Google Apps Script хранятся локально в `localStorage`.
- **Автоматическое обезличивание:** персональные данные вырезаются перед отправкой в ИИ и подставляются обратно локально при экспорте.
