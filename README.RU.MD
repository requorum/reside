# Установка ReSIDE

[RU](README.RU.MD) · [EN](README.EN.MD) · [TR](README.TR.MD)

[ReSIDE v0.0.3](https://github.com/requorum/reside/releases/tag/v0.0.3)

[![Скачивания последнего релиза](https://img.shields.io/github/downloads/requorum/reside/latest/total)](https://github.com/requorum/reside/releases/latest)

ReSIDE Server работает в Docker на вашем VPS. Панель управления открывается в браузере. Внутри контейнера один исполняемый файл. Сайт в контейнер не входит.

## Подготовка

Войдите в [личный кабинет](https://lk.re-side.dev) через Discord. Получите слоты героев и UUID аккаунта. Подготовьте чистый VPS с Debian 12/13 или Ubuntu 24.04, процессором AMD64 и правами sudo. Для HTTPS нужен публичный IPv4 на интерфейсе сервера. Разрешите входящие TCP 80 и 443. Закройте внешний доступ к 8080.

## Установка одной командой

Команда загружает установщик и запускает его с правами root. Проверьте install.sh и nginx-ip.sh до запуска. Подготовьте UUID, IP и почту для Let’s Encrypt. Запуск подразумевает согласие с условиями Let’s Encrypt.

```bash
f=$(mktemp) && wget -qO "$f" https://raw.githubusercontent.com/requorum/reside/main/install.sh && sudo bash "$f" --https
```

## Установка из архива релиза

Этот способ загружает образ из архива релиза. Сначала установите Docker Engine, Compose v2 и GitHub CLI.

```bash
gh repo clone requorum/reside reside-install && cd reside-install
gh release download v0.0.3 -R requorum/reside -p reside-docker-amd64.tar.gz
sudo bash install.sh --archive reside-docker-amd64.tar.gz
sudo bash nginx-ip.sh
```

## Настройка вручную

Чтобы только создать .env и docker-compose.yml, запустите скачанный install.sh с параметром --generate-only. Сценарий сохраняет существующие файлы. При ручном запуске установите Docker Engine с Compose v2 и загрузите образ заранее.

```bash
sudo bash install.sh --generate-only
sudo sh -c "cd /opt/reside && docker compose config --quiet && docker compose up -d"
```

## Подключение

Одобрите устройство в кабинете. Откройте [веб-клиент](https://do.re-side.dev) → Servers → Add. Введите название, адрес https://ВАШ_IP и значение RESIDE_WEB_TOKEN. После активации сохраните файл установки и папку data. Не передавайте ключи в чат.

```bash
sudo less /opt/reside/.env
sudoedit /opt/reside/.env
sudo sh -c "cd /opt/reside && docker compose up -d --force-recreate"
```

## Сертификат и продление

Сценарий nginx-ip.sh рассчитан на отдельный VPS без других сайтов на этом IP. Он использует HTTP-01, Certbot и системный таймер. Сертификат на IP действует шесть дней. Таймер проверяет продление дважды в сутки. Порт 80 должен оставаться доступным. Для NAT и IPv6 настройте прокси отдельно.

```bash
sudo systemctl list-timers reside-renew.timer
sudo /opt/reside-acme/venv/bin/certbot renew --cert-name reside-ip --dry-run
sudo nginx -t
```

## Обновление и резервная копия

Перед обновлением остановите сервер, сохраните data и .env вместе в закрытом месте. Задайте опубликованную версию в RESIDE_VERSION. Для отката верните старую версию и совместимую копию данных.

```bash
sudo sh -c 'cd /opt/reside && docker compose stop && umask 077 && tar czf /root/reside-$(date +%Y%m%d-%H%M%S).tgz .env docker-compose.yml data'
sudoedit /opt/reside/.env
sudo sh -c "cd /opt/reside && docker compose pull && docker compose up -d"
```

## Диагностика

404 на корневой странице ожидаем. При 401 проверьте токен. При 502 проверьте контейнер и одобрение устройства. При ошибке HTTPS проверьте IP, порты и таймер. MCP по умолчанию выключен. RESIDE_MCP_ENABLED=true включает /mcp с Bearer-токеном, RESIDE_MCP_ALLOW_CONTROL=true разрешает изменения. Веб-токен открывает и обычный API. Для сообщений об ошибках приложите версию, шаги и обезличенный журнал.

```bash
sudo sh -c "cd /opt/reside && docker compose ps && docker compose logs --tail 40"
sudo journalctl -u reside-renew.service -n 20
```

Для новой установки можно выбрать выпуск флагом `--version X.Y.Z`. Для существующей установки измените `RESIDE_VERSION` в `.env` вручную. Установка из архива использует локальный образ и останавливается, если его тег отличается от конфигурации Compose.

## Переменные окружения

Установщик создаёт `/opt/reside/.env`. После правок выполните `sudo docker compose up -d` из `/opt/reside`. Для существующей установки замените Compose шаблоном этой версии, сохранив собственные порты и тома. Для прямого запуска бинарника экспортируйте переменные в окружение процесса.

| Переменная | По умолчанию | Назначение |
|---|---|---|
| `RESIDE_VERSION` | `0.0.3` | Тег образа. Читает Compose. |
| `RESIDE_WEB_TOKEN` | — | Токен доступа к серверу. Для MCP минимум 32 видимых ASCII-символа. |
| `RESIDE_MCP_ENABLED` | `false` | Включает MCP для диагностики и запросов. |
| `RESIDE_MCP_ALLOW_CONTROL` | `false` | Разрешает MCP менять настройки и управлять аккаунтами. Нужен MCP_ENABLED. |
| `RESIDE_HEALTH_KEY` | — | Непустой отдельный ключ включает System Health. |
| `RESIDE_CORS_ORIGINS` | — | Дополнительные браузерные источники через запятую. Укажите точный адрес со схемой и портом, например `https://panel.example:8443`. IP без схемы означает HTTPS. Для HTTP укажите `http://` явно. Нужен `RESIDE_WEB_TOKEN`. |
| `RESIDE_LOG_ARCHIVE` | `false` | Включает архив логов с ротацией. |
| `RESIDE_SIDE_STORAGE` | `false` | Включает хранилище sys.side. Существующей базе нужен этот режим. |
| `RESIDE_SECRET_KEY` | — | Внешний ключ шифрования, Base64 от 32 байт. При отсутствии используется локальный ключ. Не менять для существующих данных. |
| `RESIDE_DATA_DIR` | `/data` | Каталог данных внутри контейнера. Другой путь требует соответствующего тома. |
| `RESIDE_DEVICE_FILE` | `/data/reside-device.bin` | Файл активации устройства. |
| `RESIDE_TLS_TERMINATED` | `1` | HTTPS завершает обратный прокси. В конфигурации установщика уже задано. |
| `RESIDE_TRUSTED_PROXY_IPS` | — | Доверенные IP обратных прокси через запятую. |
| `RESIDE_ALLOW_INSECURE_LAN` | `0` | Значение 1 разрешает небезопасный HTTP в доверенной локальной сети. |
| `RESIDE_VERBOSE_LOG` | — | Любое заданное значение включает подробный журнал. Для выключения удалите переменную. |
| `RESIDE_UI_SELECTED_PUBLICATION_INTERVAL_MS` | `50` | Интервал публикации выбранного аккаунта, мс. |
| `RESIDE_UI_FLEET_PUBLICATION_INTERVAL_MS` | `250` | Интервал публикации флота, мс. |
| `RESIDE_UI_ACCOUNTS_PUBLICATION_INTERVAL_MS` | `500` | Интервал публикации списка аккаунтов, мс. |
| `RESIDE_V2_DETAIL_BATCH_INTERVAL_MS` | `33` | Интервал пакетов подробной карты, мс. |
| `RESIDE_V2_SUMMARY_BATCH_INTERVAL_MS` | `500` | Интервал пакетов сводки, мс. |
| `RESIDE_V2_FLEET_BATCH_INTERVAL_MS` | `33` | Интервал пакетов флота, мс. |
| `RESIDE_V2_BATCH_MAX_OPERATIONS` | `128` | Порог числа операций в дельте карты. |
| `RESIDE_V2_BATCH_MAX_BYTES` | `524288` | Порог размера дельты карты, байт. |

## Клиент и расширение

Для работы с клиентом Windows [`reside-client.exe`](https://github.com/requorum/reside/releases/latest/download/reside-client.exe) нужна лицензия. Программа [`reside-remote.exe`](https://github.com/requorum/reside/releases/latest/download/reside-remote.exe) для Windows предназначена только для решения CAPTCHA. Укажите адрес сервера и токен доступа.

Если требуется расширение, скачайте [`browser-extension.zip`](https://github.com/requorum/reside/releases/latest/download/browser-extension.zip), распакуйте в отдельную папку, откройте страницу расширений браузера и загрузите эту папку в режиме разработчика.

## Настройка через MCP

Подключите MCP-совместимого агента, чтобы он мог проверять состояние сервера и аккаунтов, читать диагностические журналы и помогать с настройками модулей, условий и расписания.

1. В `.env` задайте `RESIDE_MCP_ENABLED=true`. По умолчанию MCP выключен.
2. Убедитесь, что `RESIDE_WEB_TOKEN` содержит не менее 32 видимых ASCII-символов, и пересоздайте контейнер командой `sudo docker compose up -d`.
3. Укажите агенту HTTP MCP-адрес `https://ВАШ_СЕРВЕР/mcp` и настройте заголовок `Authorization: Bearer <токен>` через хранилище секретов клиента.
4. Оставьте `RESIDE_MCP_ALLOW_CONTROL=false` для диагностики. Включите `true`, если доверенный агент должен применять настройки или управлять аккаунтами.

Веб-токен также открывает обычный API. Для стороннего агента ограничьте его доступ на обратном прокси до `POST /mcp`, а токен подставляйте на прокси.

## Локальный запуск без Docker

Положите скрипт и бинарник из релиза в одну папку. В Windows запустите `start-server.bat` рядом с `reside-server.exe`. В Linux положите `start-server.sh` рядом с `reside-server`, выполните `chmod +x reside-server start-server.sh`, затем запустите `./start-server.sh`.

Сервер слушает `http://127.0.0.1:8080`. Для запуска с MCP в Windows задайте `RESIDE_WEB_TOKEN` в терминале и запустите `start-server-mcp.bat` из него. В Linux задайте токен и `RESIDE_MCP_ENABLED=true` в окружении. При первой активации используйте UUID из личного кабинета.
