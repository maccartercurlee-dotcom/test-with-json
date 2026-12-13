# 🩺 Рабочая станция врача УЗД и акушера-гинеколога (v6.3 Universal)

Комплексная рабочая станция с **23 экспертными протоколами** по международным и российским клиническим стандартам, живыми авторасчётами, визуальным редактором «как в Word», экспортом в **DOCX / PDF**, опциональным **ИИ-ассистентом (BYOK)** и синхронизацией с **Google Диском**.

Доступна в двух форматах внутри одного архива [`uzd_clinic_suite_universal_v6_3.zip`](./uzd_clinic_suite_universal_v6_3.zip):
- **Web-версия (`Web_VPS_Universal`)** — FastAPI + Uvicorn, разворачивается на любом Linux VPS и любом домене (или по IP), а также полностью совместима с базовым скриптом [`test-with-json`](./test-with-json) (3x-ui + VLESS XHTTP Reality + Hysteria2 + Nginx).
- **Desktop-версия для Windows (`Desktop_Windows_BAT_EXE`)** — локальный запуск через `start_uzd_clinic.bat` и сборка единого автономного `UZD_Clinic_Suite.exe` через `build_exe.bat`.

---

## ⚡ Быстрая установка на VPS

### Вариант 1. После скрипта `test-with-json` (3x-ui + Nginx)
Запускайте скрипты **строго по очереди** (дождитесь завершения 1-го, сохраните логин/пароль и ссылки подписок, затем запускайте 2-й):

```bash
# 1. Базовая настройка VPN + SSL + Nginx
bash <(curl -fsSL [https://raw.githubusercontent.com/maccartercurlee-dotcom/test-with-json/main/test-with-json](https://raw.githubusercontent.com/maccartercurlee-dotcom/test-with-json/main/test-with-json))
```

```bash
# 2. Установка и подключение веб-станции УЗД (сохраняет 3x-ui, VLESS, Hysteria2 и подписки)
bash <(curl -fsSL [https://raw.githubusercontent.com/maccartercurlee-dotcom/test-with-json/main/install-uzd.sh](https://raw.githubusercontent.com/maccartercurlee-dotcom/test-with-json/main/install-uzd.sh))
```

Скрипт `install-uzd.sh` автоматически:
1. Найдёт `/etc/nginx/conf.d/decoy-master.conf`, считает настроенный домен и все субдомены (если их несколько — предложит выбрать нужный).
2. Скачает `uzd_clinic_suite_universal_v6_3.zip` из этого репозитория (или подхватит локальный ZIP из `/opt` / `/root`).
3. Развернёт Python `venv`, кириллические шрифты PDF, проверит загрузку всех **23 протоколов** и поднимет фоновый сервис `uzd-web` на `127.0.0.1:8010`.
4. Аккуратно заменит только заглушку `decoy` в выбранном блоке `server { ... }` на прокси к станции (сделав бэкап конфига в `/root/nginx_backups/` и не затрагивая пути панели и подписок 3x-ui).

### Вариант 2. Чистый Linux VPS (без 1-го скрипта)
Та же самая команда — если `decoy-master.conf` не найден, установщик сам поставит Nginx, спросит ваш домен (или настроит доступ по IP) и выпустит бесплатный HTTPS-сертификат Let's Encrypt:

```bash
bash <(curl -fsSL [https://raw.githubusercontent.com/maccartercurlee-dotcom/test-with-json/main/install-uzd.sh](https://raw.githubusercontent.com/maccartercurlee-dotcom/test-with-json/main/install-uzd.sh))
```

### Полезные флаги `install-uzd.sh`

```bash
# Автоустановка без вопросов (на основной домен из 1-го скрипта)
bash <(curl -fsSL [https://raw.githubusercontent.com/maccartercurlee-dotcom/test-with-json/main/install-uzd.sh](https://raw.githubusercontent.com/maccartercurlee-dotcom/test-with-json/main/install-uzd.sh)) --yes

# Установка на конкретный субдомен (decoy на основном домене останется нетронутым)
bash <(curl -fsSL [https://raw.githubusercontent.com/maccartercurlee-dotcom/test-with-json/main/install-uzd.sh](https://raw.githubusercontent.com/maccartercurlee-dotcom/test-with-json/main/install-uzd.sh)) --domain uzi.example.com --yes

# Установка из локального ZIP-архива или сторонней ссылки
bash <(curl -fsSL [https://raw.githubusercontent.com/maccartercurlee-dotcom/test-with-json/main/install-uzd.sh](https://raw.githubusercontent.com/maccartercurlee-dotcom/test-with-json/main/install-uzd.sh)) --zip /opt/uzd_clinic_suite_universal_v6_3.zip

# Свой порт / папка / имя сервиса (можно поднять несколько независимых копий на одном VPS)
bash <(curl -fsSL [https://raw.githubusercontent.com/maccartercurlee-dotcom/test-with-json/main/install-uzd.sh](https://raw.githubusercontent.com/maccartercurlee-dotcom/test-with-json/main/install-uzd.sh)) --domain clinic2.ru --port 8011 --dir /opt/uzd_web_2 --service uzd-web-2 --yes
```

> **Совет:** если в будущем вы повторно запустите 1-й скрипт `test-with-json` (он перезаписывает конфиги Nginx), просто запустите следом `install-uzd.sh` — интеграция восстановится за несколько секунд.

---

## 💻 Настольная версия для Windows (BAT и сборщик EXE)

1. Скачайте и распакуйте [`uzd_clinic_suite_universal_v6_3.zip`](./uzd_clinic_suite_universal_v6_3.zip).
2. Откройте папку `Desktop_Windows_BAT_EXE/`:
   - **Обычный запуск:** двойной клик по `start_uzd_clinic.bat` (сам найдёт Python и установит `python-docx` + `reportlab`).
   - **Сборка автономного `.exe`:** двойной клик по `build_exe.bat` — через 30–90 секунд в этой же папке появится единый файл `UZD_Clinic_Suite.exe` со всеми 23 протоколами.

---

## 📋 Список всех 23 экспертных протоколов

### Сосуды (5)
1. **Допплерометрия при беременности** — ISUOG 2024, центили МА/ПА/СМА/ВП, MoM ПСС СМА (Mari), CPR, классификация Стрижакова (МЗ РФ 2025).
2. **УЗДС БЦА + ВЯВ** — SRU / DEGUM / NASCET / ESVS 2023 / Gray-Weale + конструктор множественных АСБ.
3. **Артерии нижних и верхних конечностей** — ESVS 2024 / SVS, авторасчёт ЛПИ, ППИ, ΔАД, PSV Ratio, пути оттока голени (run-off).
4. **Вены нижних конечностей** — ESVS 2021–2022 / UIP / CEAP, СГВ + СПВ + конструкторы перфорантов и тромбозов (флотация).
5. **Сосуды почек** — PSV / RAR / RI / AT / AI, синдром Щелкунчика, конструкторы АСБ и добавочных ПА.

### Женское здоровье и акушерство (10 + акушерский допплер)
6. **Диагностика беременности до 10 недель** — ISUOG 2023 / NICE, авторасчёт СВД и срока по КТР, критерии неразвивающейся беременности, гематома, PUL.
7. **Экспертное УЗИ I триместра (11+0 – 13+6 нед.)** — ISUOG 2023 / FMF, КТР, ТВП/NT, носовая кость, ВП, ТР, анатомия (10 систем), средний PI МА.
8. **Экспертное УЗИ II триместра (18–21 нед.)** — ISUOG 2022 / INTERGROWTH-21st / Hadlock-4, ЦИ, ПМП и центиль, расширенная анатомия + ЭхоКГ плода, цервикометрия.
9. **Экспертное УЗИ III триместра (30–34 нед.)** — ISUOG 2024 / Hadlock-4 / Стрижаков, оценка ЗРП и макросомии, повторная анатомия, воды (ИАЖ/МВК), полная допплерометрия.
10. **УЗИ-фолликулометрия** — ESHRE / ASRM / ISUOG, мониторинг М-эхо, доминантных фолликулов и овуляции.
11. **УЗИ сердцебиения и жизнеспособности плода** — ISUOG / FMF / NICE, оценка ЧСС по сроку, критерии КТР ≥7 мм / СВД ≥25 мм.
12. **УЗ-цервикометрия** — ISUOG 2022 / FMF / КР МЗ РФ (ИЦН 2024), 3 измерения (автовыбор минимума), воронка (T/Y/V/U), проба.
13. **УЗИ молочных желез и регионарных ЛУ** — ACR BI-RADS (5th ed.) / EUSOBI, автокатегория BI-RADS 1–6.
14. **УЗИ органов малого таза** — ACR O-RADS US 2022 / IOTA / FIGO 0–8 (миомы) / MUSA (аденомиоз) / выбор органов.
15. **Расширенная кольпоскопия** — IFCPC 2011 + автокалькулятор Swede Score (0–10) + картирование по циферблату.

### Органы и ЭхоКГ (7)
16. **Эхокардиография (7 стандартных доступов)** — ASE / EACVI (без TDI), авторасчёт ППТ, ФУ, ОТС, ИММЛЖ, геометрии ЛЖ, ИОЛП, ФВ Симпсона, сДЛА + экспертный блок (AVA/DVI/SVi).
17. **УЗИ мочевыделительной системы** — EAU / SFU (гидронефроз 0–4) / Bosniak, почки, мочеточники, МП + авто-PVR + опц. простата (IPP) + выбор органов.
18. **УЗИ щитовидной и паращитовидных желез** — ACR TI-RADS (2017) / ATA / ETA, объём по Brunn, точный калькулятор TR1–TR5 и порогов ТАБ.
19. **УЗИ органов брюшной полости и почек** — EFSUMB / EASL / Tokyo Guidelines + выбор отдельных органов (печень, ЖП, ПЖЖ, селезёнка, почки).
20. **УЗИ мягких тканей** — ESSR / ACR + автопроверка красных флагов саркомы (>50 мм / субфасциально).
21. **УЗИ лимфатических узлов** — EFSUMB / Vassallo / авторасчёт индекса Солбиати (L/S).
22. **УЗИ органов мошонки** — EAU / ESUR / градация варикоцеле Sarteschi, автообъём и асимметрия яичек.

### Клинический приём (1)
23. **Приём врача акушера-гинеколога (Учётная форма № 025/у)** — Приказ Минздрава РФ № 274н от 13.05.2025, авто-ИМТ (ВОЗ), МКБ-10, конструкторы обследований и назначений по МНН, ИДС.

---

## 🔒 Приватность и 152-ФЗ

- **Zero-storage на сервере:** на VPS нет базы данных — данные пациентов не сохраняются на диск и не пишутся в access-логи; файлы `DOCX` и `PDF` формируются на лету и сразу удаляются.
- **Личные настройки только в браузере:** реквизиты клиники, ФИО врача, личный API-ключ ИИ (BYOK), единый промпт и URL/токен Google Apps Script хранятся исключительно в `localStorage` браузера врача (есть кнопка `⇄ Перенос` для экспорта/импорта в JSON).
- **Автоматическое обезличивание:** перед любым запросом к ИИ ФИО, даты рождения, телефоны, № карты и реквизиты клиники вырезаются, а при экспорте DOCX/PDF подставляются обратно локально.

---

## 🛠 Управление и диагностика на VPS

```bash
# Статус сервиса и проверка API
systemctl status uzd-web
curl -4 [http://127.0.0.1:8010/api/health](http://127.0.0.1:8010/api/health)

# Перезапуск и просмотр логов
systemctl restart uzd-web
journalctl -u uzd-web -f

# Обновление станции из нового ZIP-архива (Nginx и домен не затрагиваются)
sudo bash /opt/uzd_web/update_vps.sh /opt/uzd_clinic_suite_universal_v6_3.zip
```
