# `teyes_agps_opt` — Оптимизация A-GPS, SUPL, NTP и стабильности GNSS (`Marlin3Lite`)

Magisk-модуль для головных устройств **Teyes на Unisoc UIS7862A (`ums512_1h10_Natv`, Android 10 / SDK 29)** с комбинированным радиочипом **Marlin3Lite (`SC2355`, SDIO)**, ускоряющий поиск спутников (холодный и тёплый старт) и защищающий GNSS/Wi-Fi от сбоев прошивки.

## Зачем это нужно (проблемы стоковой прошивки)

На заводской прошивке Unisoc/Teyes выявлены 4 проблемы, замедляющие фиксацию спутников или вызывающие сбои:

1. **Китайский сервер A-GPS (SUPL):** в `/vendor/etc/supl.xml` и `/data/vendor/gnss/supl/supl.xml` прописан `supl.qxwz.com:7275`. За пределами Китая TCP-соединение к нему часто зависает по таймауту, из-за чего эфемериды и альманах не загружаются по интернету.
2. **Не задан NTP-сервер и отключён A-GPS в Android:** `settings global ntp_server` равен `null`, а `assisted_gps_enabled` может быть `0` — GNSS не получает точное сетевое время перед захватом спутников.
3. **Баг встроенной инженерной утилиты `SGPS` (`com.spreadtrum.sgps`):** одно лишь открытие приложения `SGPS` перезаписывает `/data/vendor/gnss/supl/supl.xml`, откатывая версию протокола на устаревшую `v1.0.0` и прописывая несуществующий путь к сертификату `/data/cg/supl/spirentroot.cer`.
4. **Критическая чувствительность `Marlin3Lite` к `SLEEP-ENABLE`:** переключение `SLEEP-ENABLE="FALSE"` в `/data/vendor/gnss/config/config.xml` (что часто советуют на форумах) на этом чипе ломает обмен по SDIO (`can't get version info from gnsscp in 5s!` → `getversion-trigger` → `CMD53 write failed with code -110`), из-за чего `WCND` сбрасывает весь чип `Marlin3Lite` и одновременно отваливаются **GPS, Wi-Fi и Bluetooth**.

---

## Что делает модуль (по этапам загрузки)

| Этап Magisk | Файл модуля | Действие |
|---|---|---|
| **Magic Mount** (ранняя загрузка) | `system/vendor/etc/supl.xml` | Подменяет системный шаблон `/vendor/etc/supl.xml` (используется при первом создании runtime-конфига) на `supl.google.com:7275`, `TLS`, `v2.0.0`, `SETID=IPV4`. |
| **Magic Mount** (ранняя загрузка) | `system/etc/gps_debug.conf` | Переопределяет отладочный конфиг Android GNSS Framework (`SUPL_HOST`, `SUPL_PORT`, `SUPL_VER`, `SUPL_MODE`). |
| **`post-fs-data`** (до старта `vendor.gnss_service_sprd`) | `post-fs-data.sh` | Исправляет и защищает рабочий runtime-файл `/data/vendor/gnss/supl/supl.xml` (автоматически «лечит» откат после открытия `SGPS`) и принудительно удерживает `SLEEP-ENABLE="TRUE"` в `/data/vendor/gnss/config/config.xml`. Сохраняет правильные права (`system:system`, `0660`/`0666`) и SELinux-контекст (`u:object_r:gnss_file:s0`). |
| **`late_start`** (после загрузки системы) | `service.sh` | Дожидается `sys.boot_completed=1` (до 60 с) и включает `assisted_gps_enabled=1` и `ntp_server=ru.pool.ntp.org`. |
| **Удаление модуля** | `uninstall.sh` | Возвращает в `/data/vendor/gnss/supl/supl.xml` заводские значения (`supl.qxwz.com:7275`, `TLS=TRUE`, `SETID=IMSI`) и удаляет глобальный `ntp_server`. |

---

## Подробное описание всех настроек

### 1. Конфигурация SUPL (`supl.xml`)

Используется нативным GNSS-демоном Unisoc (`vendor.gnss_service_sprd`).
* Системный шаблон: `/vendor/etc/supl.xml` (подменяется через Magic Mount).
* Рабочий runtime-файл: `/data/vendor/gnss/supl/supl.xml` (обновляется в `post-fs-data.sh` при каждой загрузке).

| Параметр | Сток | Значение в модуле | За что отвечает и почему выбрано это значение |
|---|---|---|---|
| `SERVER-ADDRESS` | `supl.qxwz.com` | **`supl.google.com`** | Адрес SUPL-сервера A-GPS (выдача эфемерид, альманаха, грубых координат и времени по интернету). Сервер Google стабильно доступен по всему миру и отдаёт данные за доли секунды, в отличие от китайского `supl.qxwz.com`. |
| `SERVER-PORT` | `7275` | **`7275`** | Стандартный порт SUPL поверх **TLS** (`7276` используется для незашифрованного TCP). В замерах на ГУ порт `7275` с TLS показал более быстрый холодный старт и лучшую точность, чем `7276` без TLS. |
| `TLS-ENABLE` | `TRUE` | **`TRUE`** | Включает шифрованное TLS-соединение к `supl.google.com:7275`. |
| `CER-VERIFY` | `FALSE` | **`FALSE`** | Отключает строгую проверку цепочки корневых сертификатов SUPL-клиентом Unisoc. Необходимо на Android 10, поскольку встроенный сертификат `spirentroot.cer` не содержит корневой CA Google; при `TRUE` TLS-рукопожатие к `supl.google.com` рвётся. |
| `SUPL-MODE` | `msb` | **`msb`** | Режим расчёта координат **MS-Based** (Mobile Station Based): устройство скачивает с сервера эфемериды/помощь и само вычисляет координаты по сигналам спутников. Для автонавигации оптимально (в отличие от `msa`, где расчёт идёт на сервере и зависит от постоянного канала). |
| `SUPL-VERSION` | `v2.0.0` *(SGPS сбрасывает на `v1.0.0`)* | **`v2.0.0`** | Версия протокола OMA SUPL. **SUPL 2.0** поддерживает мультисистемные созвездия (GPS + GLONASS + Galileo), тогда как `v1.0.0` ограничен только GPS. Модуль восстанавливает `v2.0.0` после каждого случайного открытия `SGPS`. |
| `SETID` | `IMSI` | **`IPV4`** | Идентификатор клиента в SUPL-сессии. Автомобильные ГУ часто работают через Wi-Fi/точку доступа телефона без активной SIM-карты (`IMSI` отсутствует или невалиден). Режим `IPV4` позволяет корректно устанавливать A-GPS-сессию по любому интернет-подключению (Wi-Fi или LTE-модем). |
| `SUPL-CER` | `/data/vendor/gnss/supl/spirentroot.cer` *(SGPS портит на `/data/cg/...`)* | **`/data/vendor/gnss/supl/spirentroot.cer`** | Корректный путь к файлу сертификата в Android 10 (вместо устаревшего пути `/data/cg/supl/...`, который ошибочно пишет `SGPS`). |
| `ENABLE-FW-SUPLCFG` | `FALSE` | `FALSE` *(без изменений)* | Запрещает фреймворку перезаписывать нативный `supl.xml` неполными параметрами оператора. |

---

### 2. Конфигурация Android GNSS Framework (`gps_debug.conf`)

Расположение: `/system/etc/gps_debug.conf` (подменяется через Magic Mount). Читается Android `GnssLocationProvider` на уровне фреймворка.

| Параметр | Сток | Значение в модуле | За что отвечает |
|---|---|---|---|
| `SUPL_HOST` | `#SUPL_HOST=...` (закомментирован) | **`supl.google.com`** | Передаёт адрес SUPL-сервера в Android Location Framework, чтобы он совпадал с нативным `supl.xml`. |
| `SUPL_PORT` | `#SUPL_PORT=7275` | **`7275`** | Порт SUPL для уровня Android Framework. |
| `SUPL_VER` | `#SUPL_VER=0x20000` | **`0x20000`** | Флаг протокола SUPL 2.0 (`0x20000` = v2.0, `0x10000` = v1.0). |
| `SUPL_MODE` | `#SUPL_MODE=1` | **`1`** | Битовая маска режима: `1` = **MSB** (MS-Based), `2` = MSA. |
| `#LPP_PROFILE` | закомментирован | **оставлен закомментированным** | Профиль LTE Positioning Protocol. В A/B-тесте `T1` принудительное включение `LPP_PROFILE=1` не дало ускорения (стало даже медленнее и хуже по точности: `10–11 м` против `7 м` на стоке). |
| `#A_GLONASS_POS_PROTOCOL_SELECT` | закомментирован | **оставлен закомментированным** | Выбор протокола A-GLONASS. Аналогично тесту `T1`, принудительное значение `6` не улучшило захват GLONASS. |
| `NFW_PROXY_APPS` | `com.spreadtrum.proxy.*` | **без изменений** | Список системных прокси-приложений Unisoc для Non-Framework Location (обязательно сохранять для Android 10). |

---

### 3. Конфигурация GNSS-модема (`config.xml`)

Расположение: `/data/vendor/gnss/config/config.xml`. Управляет работой GNSS-процессора `Marlin3Lite`.

| Параметр | Что делает модуль | За что отвечает |
|---|---|---|
| `SLEEP-ENABLE` | **Принудительно удерживает `TRUE`** в `post-fs-data.sh` | Управляет согласованием режима сна между GNSS и общим менеджером питания чипа `Marlin3Lite` (`WCN SLP_MGR`). **Критически важно:** при `FALSE` (тест `T4`) прошивка `gnsscp` не отвечает в течение 5 с (`can't get version info from gnsscp in 5s!` → `getversion-trigger`), `WCND` сбрасывает весь комбо-чип по SDIO (`CMD53 -110`), в результате **пропадают GPS, Wi-Fi и Bluetooth**. |
| `CP-MODE` | **Не перезаписывается автоматически** *(см. рекомендацию ниже)* | Битовая маска активных спутниковых созвездий на GNSS-модеме (расшифрована из `SGPS.apk` / `SgpsUtils.smali`). |
| `GPS-IMG-MODE` | **Без изменений (`GNSS_MODEM`)** | Режим образа GNSS-модема. На данной плате существует только раздел `gnssmodem` (раздела `gnssbdmodem` нет), поэтому значение менять нельзя. |

#### Расшифровка битовой маски `CP-MODE` (из `SGPS.apk`)

Каждый бит в шестнадцатеричной маске `CP-MODE` включает своё спутниковое созвездие:

| Бит (hex) | Десятичное | Созвездие |
|---|---|---|
| `0x01` | `1` | **GPS** |
| `0x02` | `2` | **BeiDou B1I (BD2)** |
| `0x04` | `4` | **GLONASS** |
| `0x08` | `8` | **BeiDou B1C (BD3)** |
| `0x10` | `16` | **Galileo** |

Проверенные комбинации на `Teyes UIS7862A` (`Marlin3Lite_AB_0x2355B001`):

| `CP-MODE` | NMEA-команда модему | Созвездия | Статус на UIS7862A / Marlin3Lite |
|---|---|---|---|
| `0x5` | `$PSPRD,00,3,5` | GPS + GLONASS | Заводской сток. Стабильно, но меньше спутников (`~11` в работе, `hAcc ~10 м`). |
| **`0x15`** | **`$PSPRD,00,3,21`** | **GPS + GLONASS + Galileo** | **Рекомендуемый оптимум.** Стабильно, активно использует Galileo, увеличивает число спутников в решении до **`16`** и улучшает точность `hAcc` до **`7.0 м`**. |
| `0x7` | `$PSPRD,00,3,7` | GPS + BD2 + GLONASS | **Не рекомендуется** — на платах без раздела `gnssbdmodem` может вызывать нестабильность GNSS. |
| `0x13` / `0x19` | `$PSPRD,00,3,19` / `25` | GPS + BD2/B1C + Galileo | **ОПАСНО!** На проверенном ГУ с `Marlin3Lite` вызывает `getversion-trigger`, перезапуск `WCND` и отвал Wi-Fi/BT/GPS. |

> **Как безопасно включить `CP-MODE="0x15"` (GPS + GLONASS + Galileo):**
> Модуль намеренно не перезаписывает `CP-MODE` автоматически, чтобы оставаться безопасным для всех ревизий GNSS-модемов. Если на вашем ГУ чип `Marlin3Lite` с прошивкой, поддерживающей Galileo (`0x15`), режим можно включить одной командой через ADB с последующей перезагрузкой:
> ```bash
> adb shell "su -c 'sed -i \"s/NAME=\\\"CP-MODE\\\" VALUE=\\\"[^\\\"]*\\\"/NAME=\\\"CP-MODE\\\" VALUE=\\\"0x15\\\"/\" /data/vendor/gnss/config/config.xml && chown system:system /data/vendor/gnss/config/config.xml && chmod 0666 /data/vendor/gnss/config/config.xml && chcon u:object_r:gnss_file:s0 /data/vendor/gnss/config/config.xml'"
> adb reboot
> ```
> Для возврата на стоковый `GPS + GLONASS` замените `0x15` обратно на `0x5` и перезагрузите ГУ.

---

### 4. Системные настройки Android (`settings global`)

Применяются в `service.sh` после полной загрузки Android (`sys.boot_completed=1`):

| Ключ | Значение | За что отвечает |
|---|---|---|
| `assisted_gps_enabled` | **`1`** | Разрешает Android Location Framework использовать сетевую помощь A-GPS (SUPL + сетевое время) при запуске GNSS. |
| `ntp_server` | **`ru.pool.ntp.org`** | Региональный NTP-сервер точного времени (XTRA/NTP time injection). Точное системное время критично для быстрого холодного старта GPS. *(Если вы находитесь в другом регионе, можно заменить на `pool.ntp.org` или локальный пул, например `europe.pool.ntp.org`, в файле `service.sh`.)* |

---

## Результаты A/B-тестирования на реальном ГУ

Все тесты проведены в одной точке на открытой парковке (`ums512_1h10_Natv`, `Marlin3Lite_AB_0x2355B001`, активный модуль `teyes_gpu_perf` `614.4 МГц`). В холодных тестах `T0`–`T4` перед перезагрузкой удалялся кэш эфемерид `/data/vendor/gnss/FlashCfg.cg` для честного измерения холодного старта.

| Тест | Конфигурация | Время до 1-го фикса (от старта / после сети) | Спутники (видно / в работе) | Точность `hAcc` (мед / p95) | Стабильность Wi-Fi / BT / SDIO | Итог |
|---|---|---|---|---|---|---|
| **T0 (холодный)** | **`0x15` + `supl.google.com:7275` TLS `v2.0.0` `IPV4` + `SLEEP=TRUE`** | **+52.2 с** (**+9.8 с** после сети) | **17 / 16** (GPS 4, GLO 9, **GAL 3**) | **7.0 / 7.0 м** (дрейф `0.0 м`) | `wlan0` OK, `0` CMD53, `0` крашей BT | **Победитель** |
| T1 (холодный) | То же + `LPP_PROFILE=1` + `A_GLONASS=6` | +56.5 с (+12.4 с после сети) | 16 / 10 | 10.0 / 11.0 м | OK | Хуже T0 |
| T2 (холодный) | `0x15` + `supl.google.com:7276` (`TLS=FALSE`) | +54.7 с (+11.1 с после сети) | 14 / 12 | 11.0 / 14.0 м (дрейф `0.25 м`) | OK | Хуже T0 |
| T3 (холодный) | Сток `0x5` (GPS+GLONASS) + `7275` TLS | +56.2 с (+10.5 с после сети) | 13 / 11 | 10.0 / 11.0 м | OK | Хуже T0 |
| T4 (холодный) | `0x15` + `7275` TLS + **`SLEEP-ENABLE=FALSE`** | **нет фикса** | 0 / 0 | — | **FAIL:** `getversion-trigger`, `CMD53 -110`, пропал `wlan0` | **Опасно** |
| **T5 (тёплый, финал)** | **Профиль T0 с сохранённым `FlashCfg.cg`** | **+44.9 с** (**+6.2 с** после сети) | **8 сразу → 11+ за 40 с** | **7.0 м** | `wlan0` OK, `0` CMD53, `0` крашей BT | **Рабочий профиль** |

---

## Проверка после установки

После установки ZIP-архива и перезагрузки ГУ проверьте применённые параметры:

```bash
adb shell "su -c '
echo \"=== SUPL runtime ===\"
grep -E \"SERVER-ADDRESS|SERVER-PORT|TLS-ENABLE|CER-VERIFY|SUPL-MODE|SUPL-VERSION|SETID|SUPL-CER\" /data/vendor/gnss/supl/supl.xml
echo \"=== GNSS config ===\"
grep -E \"SLEEP-ENABLE|CP-MODE|GPS-IMG-MODE\" /data/vendor/gnss/config/config.xml
echo \"=== Android global ===\"
echo -n \"assisted_gps_enabled: \"; settings get global assisted_gps_enabled
echo -n \"ntp_server: \"; settings get global ntp_server
echo \"=== gps_debug.conf ===\"
grep -E \"^SUPL_\" /system/etc/gps_debug.conf
'"
```

Ожидаемый результат:
* `SERVER-ADDRESS="supl.google.com"`, `SERVER-PORT="7275"`, `TLS-ENABLE="TRUE"`, `CER-VERIFY="FALSE"`, `SUPL-MODE="msb"`, `SUPL-VERSION="v2.0.0"`, `SETID="IPV4"`, `SUPL-CER="/data/vendor/gnss/supl/spirentroot.cer"`
* `SLEEP-ENABLE="TRUE"`
* `assisted_gps_enabled: 1`
* `ntp_server: ru.pool.ntp.org`
* `SUPL_HOST=supl.google.com`, `SUPL_PORT=7275`, `SUPL_VER=0x20000`, `SUPL_MODE=1`

---

## Важные предостережения

1. **Никогда не останавливайте сервис `vendor.gnss_service_sprd` на работающем ГУ** (`stop vendor.gnss_service_sprd`): `system_server` теряет HAL-сервис, срабатывает Android Watchdog и устройство уходит в цикл мягких перезагрузок (soft-bootloop каждые ~100 с). Все изменения конфигов GNSS применяйте только через полную перезагрузку (`reboot`).
2. **Не выставляйте `SLEEP-ENABLE="FALSE"`** — на `Marlin3Lite` это гарантированно приводит к сбою `WCND`/`CMD53 -110` и отключению Wi-Fi и GPS.
3. **Не включайте BeiDou-режимы `0x19` / `0x13`** в `SGPS` на платах без раздела `gnssbdmodem`.
4. **Если вы всё же открывали приложение `SGPS`**, перезагрузите ГУ — скрипт `post-fs-data.sh` автоматически восстановит `SUPL-VERSION="v2.0.0"` и путь к `spirentroot.cer` до запуска GNSS-сервиса.

---

## Удаление / откат

Удалите модуль в **Magisk Manager → Модули** и перезагрузите ГУ.
* Magic Mount автоматически вернёт оригинальные `/vendor/etc/supl.xml` и `/system/etc/gps_debug.conf`.
* Встроенный `uninstall.sh` восстановит в `/data/vendor/gnss/supl/supl.xml` заводские значения (`supl.qxwz.com:7275`, `TLS=TRUE`, `SETID=IMSI`) и удалит глобальный ключ `ntp_server`.
