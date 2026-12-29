# Teyes UIS7862A Magisk Modules

Набор лёгких Magisk-модулей для головных устройств **Teyes** на платформе **Unisoc UIS7862A (`ums512_1h10_Natv`, Android 10 / SDK 29, Magisk)**.

Модули переносят системные твики из `/data/adb/service.d/` в удобный модульный формат с корректным удалением (`uninstall.sh`), отображением в Magisk Manager и безопасным запуском без блокировки загрузки системы.

## Состав репозитория

| Модуль | Версия | Назначение | Подробное описание |
|---|---|---|---|
| [`teyes_gpu_perf`](teyes_gpu_perf/) | `1.0` | Профиль производительности Mali-G52: `polling_interval = 30 мс`, `min_freq = 614.4 МГц` (штатный термоконтроль остаётся активным) | [teyes_gpu_perf/README.md](teyes_gpu_perf/README.md) |
| [`teyes_remote_access`](teyes_remote_access/) | `1.0` | Включение ADB over TCP (порт `5555`) после загрузки и watchdog для WireGuard-туннеля `Teyes` | [teyes_remote_access/README.md](teyes_remote_access/README.md) |
| [`teyes_agps_opt`](teyes_agps_opt/) | `1.0` | Оптимизация A-GPS (`supl.google.com:7275` TLS v2.0 `IPV4`), NTP (`ru.pool.ntp.org`), `assisted_gps_enabled=1` и защита `SLEEP-ENABLE=TRUE` для `Marlin3Lite` | [teyes_agps_opt/README.md](teyes_agps_opt/README.md) |

## Целевое устройство

* **Модель / плата:** `ums512_1h10_Natv` (`UMS512-AB` / `SC7862`, `arm64-v8a`)
* **Экран:** `2000×1200`
* **ОС / ядро:** Android 10 (API 29), Linux `4.14.133`
* **GPU:** ARM Mali-G52 MP2 (`r1p0`, `mali_gondul`, `/sys/class/devfreq/60000000.gpu`)
* **Root:** Magisk (`31.1+`, протестировано на `31100`)

## Сборка ZIP-архивов

В корне репозитория есть скрипт `build.sh`, который упаковывает модули с переводами строк `LF` и корректными правами доступа (`0755` для `.sh`, `0644` для `module.prop`):

```bash
./build.sh
```

Готовые архивы появятся в каталоге `dist/`:
* `dist/teyes_gpu_perf-v1.0.zip`
* `dist/teyes_remote_access-v1.0.zip`
* `dist/teyes_agps_opt-v1.0.zip`

*(Можно также собрать один конкретный модуль: `./build.sh teyes_gpu_perf`.)*

## Установка

### Вариант 1: через Magisk Manager
1. Скачайте нужный `.zip` из `dist/` (или Releases).
2. Откройте **Magisk Manager → Модули → Установить из хранилища**.
3. Выберите архив и перезагрузите ГУ.

### Вариант 2: через ADB
```bash
adb push dist/teyes_gpu_perf-v1.0.zip /data/local/tmp/
adb shell "su -c 'magisk --install-module /data/local/tmp/teyes_gpu_perf-v1.0.zip && rm -f /data/local/tmp/teyes_gpu_perf-v1.0.zip'"
adb reboot
```

> **Примечание:** если ранее использовались аналогичные скрипты в `/data/adb/service.d/` (`90-gpu-perf.sh`, `adbd_tcp.sh`, `wg_watchdog.sh`), удалите их, чтобы избежать дублирования при загрузке.

## Удаление и откат

Любой модуль можно отключить или удалить прямо в **Magisk Manager → Модули** (после перезагрузки изменения откатятся), либо через `uninstall.sh`, который встроен в каждый модуль.

## Структура репозитория

```text
.
├── README.md
├── build.sh
├── .gitignore
├── teyes_gpu_perf/
│   ├── README.md
│   ├── module.prop
│   ├── customize.sh
│   ├── service.sh
│   └── uninstall.sh
├── teyes_remote_access/
│   ├── README.md
│   ├── module.prop
│   ├── customize.sh
│   ├── service.sh
│   ├── uninstall.sh
│   ├── adbd_tcp.sh
│   └── wg_watchdog.sh
└── teyes_agps_opt/
    ├── README.md
    ├── module.prop
    ├── customize.sh
    ├── post-fs-data.sh
    ├── service.sh
    ├── uninstall.sh
    └── system/
        ├── etc/
        │   └── gps_debug.conf
        └── vendor/
            └── etc/
                └── supl.xml
```
