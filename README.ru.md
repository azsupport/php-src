# PHP для FreeBSD: ветки исходников с исправлениями безопасности

[English](README.md) · **Русский** — перевод; если они разойдутся, верен английский текст.

**PHP 5.6–8.6 для FreeBSD 15 с исправлениями безопасности: исходники, тарболы релизов и пакеты.**

## Содержание

- [Зачем](#зачем)
- [Что это](#что-это)
- [Быстрый старт](#быстрый-старт)
- [Ветки](#ветки)
  - [Патчи портов FreeBSD: что применено и что нет](#патчи-портов-freebsd-что-применено-и-что-нет)
- [Сборка на FreeBSD из тарбола релиза](#сборка-на-freebsd-из-тарбола-релиза)
  (файл модуля Apache, `LoadModule`)
  - [PHP 8.6](#php-86), [8.5](#php-85), [8.4](#php-84), [8.3](#php-83), [8.2](#php-82), [8.1](#php-81), [7.4](#php-74), [5.6](#php-56)
  - [azbsd-ports.sh: пакеты и что войдёт в PHP](#azbsd-portssh-пакеты-и-что-войдёт-в-php)
  - [Встроенный OPcache и запрет загрузки расширений](#встроенный-opcache-и-запрет-загрузки-расширений)
  - [Кто собрал PHP](#кто-собрал-php)
  - [Расширения PECL](#расширения-pecl)
  - [OpenSSL](#openssl)
  - [Встроенный curl](#встроенный-curl)
  - [Встроенная PCRE](#встроенная-pcre)
- [Пакеты: репозиторий azbsd](#пакеты-репозиторий-azbsd)
- [FFmpeg для видеосайтов](#ffmpeg-для-видеосайтов)
- [ImageMagick 6 и 7 для видеосайтов](#imagemagick-6-и-7-для-видеосайтов)
- [Как приходят обновления](#как-приходят-обновления)
  - [Проверка апстрима](#проверка-апстрима)
  - [Патчи совместимости сборки](#патчи-совместимости-сборки)
  - [Опции сборки](#опции-сборки)
  - [Бэкпорты](#бэкпорты)
  - [Токен](#токен)
- [Авторы и лицензии](#авторы-и-лицензии)

## Зачем

Приложения живут дольше версий PHP. У PHP 5.6, 7.4 и 8.1 закончилась поддержка, из портов FreeBSD они ушли (в дереве
на 03.12.2026 — PHP 8.2–8.6), а сайты на них работают, и на современной FreeBSD старый PHP даже не собирается: его
ломают GCC 14 и новее, clang 16 и новее, OpenSSL 3, libxml2 2.12 и bison 3. Этот форк держит каждую из этих версий
собираемой на FreeBSD 15 и закрытой от известных сегодня уязвимостей и выпускает её тарболами релизов и пакетами
репозитория azbsd.

## Что это

Готовые к сборке исходники PHP для серверов FreeBSD (amd64), где PHP
собирают вручную, а не ставят из портов или пакетов: по ветке `freebsd/<версия>` на
каждую версию PHP. Каждая ветка начинается с официального релиза php-src, 5.6, 7.4 и
8.1, у которых закончилась поддержка, — с последнего, а исправления безопасности,
вышедшие после него, — патчами этого форка, у каждого его источник; поверх —
небольшой отобранный набор патчей портов FreeBSD и исправления для современной
FreeBSD.

| Зачем | Что это даёт |
|---|---|
| Исправления безопасности | для каждой версии PHP, которая ещё работает на сервере, — в тот же день и без ожидания портов: официальные релизы php-src для 8.2–8.6; для 5.6, 7.4 и 8.1, у которых закончилась поддержка, — их последний релиз и исправления после него нашими патчами, у каждого назван источник его кода (php-src, бэкпорты Remi Collet, дистрибутивы, наши) |
| Тарболы релизов | каждое обновление, с уже сгенерированными `configure` и парсерами bison/re2c: на сервере нужны только компилятор C и `make` — как с тарболами с php.net (с [расширениями PECL](#расширения-pecl) внутри PHP — ещё autoconf) |
| Один PHP, в который встроено всё | расширения, [расширения PECL](#расширения-pecl) (из azsupport/ports), [curl](#встроенный-curl) с его библиотеками, [PCRE](#встроенная-pcre), а при желании и [OPcache](#встроенный-opcache-и-запрет-загрузки-расширений), без загрузки расширений во время работы |
| Несколько версий рядом | PHP 5.6, 7.4, 8.1, 8.2, 8.3, 8.4, 8.5 и 8.6: пакетами репозитория azbsd (ядро `phpXY` и по пакету на модуль или `phpXY-static`, собранный на сервере) все в `/usr/local`, с версией в именах (`bin/php84`, `sbin/php-fpm84` со своим rc.d-скриптом `php_fpm84`, `etc/php84`), или каждая в своём `/usr/local/phpXY`; у каждой свой файл модуля Apache (`libphp86.so`, …, `libphp56.so`) |
| Скорость | пакеты [azsupport/ports](https://github.com/azsupport/ports) собирают PHP на GCC 16: с ним Zend VM держит свои регистры в глобальных регистровых переменных (у clang их нет): `Zend/bench.php` и `micro_bench.php` на 33–44% быстрее, чем с clang 19 базовой системы, у 7.4 и на 36–38% у 8.3 без OPcache (5–15% с его JIT), и через `libphp.so` mod_php — столько же (по замерам бенчмарка сборок, он хранится приватно) |
| Скрипты | [`config-check.sh`](tools/config-check.sh) записывает опции configure того PHP, что стоит на сервере; [`azbsd-ports.sh`](tools/azbsd-ports.sh) ставит пакеты azbsd или выбирает, что войдёт в PHP, диалогами — как `make config` портов, — и собирает его пакет |
| Пакеты | репозиторий pkg [azbsd](#пакеты-репозиторий-azbsd) для FreeBSD 15, собранный из портов FreeBSD в [azsupport/ports](https://github.com/azsupport/ports), <!--n:packages-->851 пакет<!--/n--> для x86-64-v3 и x86-64-v2: PHP этого форка так, как он в портах (ядро `phpXY`, модуль Apache `apache24-phpXY` и по пакету на модуль), nginx, `curl`, `ffmpeg`, `imagemagick6`, `imagemagick7`, OpenSearch и остальное (их библиотеки — пакет `azbsd`) |
| Проверки | ежедневная [проверка апстрима](#проверка-апстрима): встроенный код, порты FreeBSD и конец поддержки PHP |

Не связано с PHP Group, Remi Collet и проектом FreeBSD.
Предоставляется как есть, без гарантий, — [aZBSD.com](https://azbsd.com) и [aZsupport.com](https://azsupport.com).

## Быстрый старт

Пакеты — от root на сервере с FreeBSD 15 (amd64):

```sh
fetch https://github.com/azsupport/php-src/releases/download/azbsd-ports/azbsd-ports.sh
sh azbsd-ports.sh --repo
pkg install -r azbsd php84 php84-fpm php84-opcache php84-mbstring
```

PHP, собранный на сервере из тарбола релиза: [Сборка на FreeBSD из тарбола релиза](#сборка-на-freebsd-из-тарбола-релиза).

## Ветки

| Ветка | PHP | Источник | Поддержка источника | Тарбол |
|---|---|---|---|---|
| [`freebsd/8.6`](https://github.com/azsupport/php-src/tree/freebsd/8.6) | 8.6.x | новейший официальный релиз (теги `php-8.6.N` в [php/php-src](https://github.com/php/php-src)) | активная поддержка до 31.12.2028, исправления безопасности до 31.12.2030 | [latest](https://github.com/azsupport/php-src/releases/tag/freebsd-8.6-latest) |
| [`freebsd/8.5`](https://github.com/azsupport/php-src/tree/freebsd/8.5) | 8.5.x | новейший официальный релиз (`php-8.5.N`) | активная поддержка до 31.12.2027, исправления безопасности до 31.12.2029 | [latest](https://github.com/azsupport/php-src/releases/tag/freebsd-8.5-latest) |
| [`freebsd/8.4`](https://github.com/azsupport/php-src/tree/freebsd/8.4) | 8.4.x | новейший официальный релиз (`php-8.4.N`) | исправления безопасности до 31.12.2028 | [latest](https://github.com/azsupport/php-src/releases/tag/freebsd-8.4-latest) |
| [`freebsd/8.3`](https://github.com/azsupport/php-src/tree/freebsd/8.3) | 8.3.x | новейший официальный релиз (`php-8.3.N`) | исправления безопасности до 31.12.2027 | [latest](https://github.com/azsupport/php-src/releases/tag/freebsd-8.3-latest) |
| [`freebsd/8.2`](https://github.com/azsupport/php-src/tree/freebsd/8.2) | 8.2.x | новейший официальный релиз (`php-8.2.N`) | исправления безопасности до 31.12.2026 | [latest](https://github.com/azsupport/php-src/releases/tag/freebsd-8.2-latest) |
| [`freebsd/8.1`](https://github.com/azsupport/php-src/tree/freebsd/8.1) | 8.1.34 + исправления | последний официальный релиз (`php-8.1.34`) и [исправления после него](freebsd/patches/8.1) патчами, у каждого его источник; один из источников — Remi Collet, [`PHP-8.1-security-backports`](https://github.com/remicollet/php-src-security/tree/PHP-8.1-security-backports) | поддержка закончилась 31.12.2025 | [latest](https://github.com/azsupport/php-src/releases/tag/freebsd-8.1-latest) |
| [`freebsd/7.4`](https://github.com/azsupport/php-src/tree/freebsd/7.4) | 7.4.33 + исправления | последний официальный релиз (`php-7.4.33`) и [исправления после него](freebsd/patches/7.4) патчами, у каждого его источник; один из источников — Remi Collet, [`PHP-7.4-security-backports`](https://github.com/remicollet/php-src-security/tree/PHP-7.4-security-backports) | поддержка закончилась 28.11.2022 | [latest](https://github.com/azsupport/php-src/releases/tag/freebsd-7.4-latest) |
| [`freebsd/5.6`](https://github.com/azsupport/php-src/tree/freebsd/5.6) | 5.6.40 + исправления | последний официальный релиз (`php-5.6.40`) и [исправления после него](freebsd/patches/5.6) патчами, у каждого его источник (первый — поддержка OpenSSL 1.1; OpenSSL 3 — патчем совместимости); один из источников — Remi Collet, [`PHP-5.6-security-backports-openssl11`](https://github.com/remicollet/php-src-security/tree/PHP-5.6-security-backports-openssl11) | поддержка закончилась 31.12.2018 | [latest](https://github.com/azsupport/php-src/releases/tag/freebsd-5.6-latest) |

Ссылки на тарболы ведут на релизы `freebsd-<версия>-latest`.

**5.6, 7.4 и 8.1: последний релиз и исправления после него.** С 16.12.2026 эти три ветки
начинаются с официальных тегов php-src, как и остальные: `php-5.6.40`, `php-7.4.33` и `php-8.1.34`.
Каждое исправление безопасности, вышедшее после тега, — патч этого форка,
`freebsd/patches/<версия>/backport-NNN-*.patch`, по номеру в порядке выхода, а его строка `Origin:`
называет, откуда его код: коммит php-src с автором, днём и веткой и кто перенёс его на старую
версию, где это понадобилось (Remi Collet, Ondřej Surý и другие, кто работает в ветках Remi); или
кто его написал, где это не коммит php-src. `Via:` называет коммиты ветки Remi Collet, чей перенос
взят в патч (с 19.12.2026 каждый его новый коммит сначала сверяется с исправлением php-src, которое он
переносит: где это то же исправление как есть, патч — коммит php-src, без `Via:`; что вышло — строка
`Compared:`): его ветки ([remicollet/php-src-security](https://github.com/remicollet/php-src-security)) —
один из источников этих исправлений, наряду с php-src, дистрибутивами и нашими. README ветки и
заметки каждого релиза перечисляют их все. Это тот же код, что тег с веткой Remi поверх, — проверено
сборкой обоих и сравнением деревьев: отличаются только NEWS и двоичные файлы тестов, которые патч
нести не может, с тестами, которым они нужны, а в 5.6 — встроенная SQLite в ext/sqlite3 (наши порты
собирают PHP с SQLite системы, копия не нужна; aZ 19.12.2026). Новые коммиты веток Remi разбираются в новые патчи
([проверка апстрима](#проверка-апстрима), [`freebsd/remi.conf`](freebsd/remi.conf)).

**Наши патчи и патчи Remi Collet.** Где его ветка и наш патч закрывают одно и то же, ни один не заменяет
другой, пока не сравнён код: остаётся лучший, а что лучше в другом — добавляется к нему. Из <!--n:remi_compared-->546 пар<!--/n-->,
сверенных код против кода (на <!--n:remi_day-->19.12.2026<!--/n-->), его коммит — патч исправления в
<!--n:remi_theirs-->213<!--/n-->, наш идёт поверх него в <!--n:remi_combined-->59<!--/n--> (где наш делает больше), к
ветке неприменимы — <!--n:remi_not_needed-->95<!--/n-->.

**Релиз безопасности PHP от 17.12.2026** (PHP 8.2.37, 8.3.38, 8.4.29, 8.5.14 и 8.6.1: GHSA-6mvj-rw88-vq2q,
GHSA-q3c8-9r63-7m6r, GHSA-626f-5vcj-8h2p, GHSA-2cjx-4p9f-p5vq, GHSA-q8fm-p8fx-h6r6, GHSA-2pc2-jj6q-5rph,
GHSA-588p-2r25-9crr, GHSA-72xx-jh52-448m, GHSA-846w-7xwm-8x7c, GHSA-jh9v-8282-q3w8, GHSA-8mvj-9vcm-2r68,
GHSA-m3cq-rxj5-32q9, GHSA-2j6r-mvv5-p6pf, GHSA-8w5p-3fr7-83xp, GHSA-m3cg-vcm6-v2vc): `freebsd/8.2`–`freebsd/8.6`
собираются из этих выпусков; в `freebsd/7.4` и `freebsd/8.1` исправления — патчи серии
[`backport-088`–`backport-105`](freebsd/patches/7.4) и [`backport-041`–`backport-063`](freebsd/patches/8.1), каждый
сначала сверен с исправлением php-src, которое он переносит (строка `Compared:`: из 46 коммитов веток Remi Collet 20 —
это исправление как есть, 22 переносят его на старую версию верно и полностью, в 2 наш поверх, 2 — только его NEWS);
7.4 не нужны ни исправление переходов часового пояса (GHSA-2cjx-4p9f-p5vq: этот код появился в 8.1), ни исправления
JIT. В `freebsd/5.6` их пока нет: в ветке 5.6 у Remi Collet нет коммитов с 04.12.2026.

**Релиз безопасности PHP от 21.10.2026** (CVE-2026-109618, CVE-2026-109619,
[анонс](https://www.php.net/archive/2026.php)):

| Ветка | Исправление | Замечание |
|---|---|---|
| `freebsd/8.2`, `freebsd/8.3`, `freebsd/8.4` | официальные исправленные релизы 8.2.35, 8.3.36 и 8.4.27 | полное исправление |
| `freebsd/7.4`, `freebsd/8.1` | коммит «Avoid state corruption via bailout» (Arnaud Le Blanc) — минимальный бэкпорт в исходниках, который команда безопасности PHP дала для 7.4, 8.0 и 8.1, патч серии (из веток Remi Collet) | меньше полного исправления 8.2+ (например, session upload progress в нём выключен в коде): меры в конфигурации из анонса оставьте |
| `freebsd/5.6` | перенос того же коммита на движок PHP 5 (Ondřej Surý, в ветке Remi Collet с 17.11.2026), патч серии, и наш поверх него (ниже) | без проверки в апстриме: меры в конфигурации из анонса оставьте |

Перенос для 5.6:

| В PHP 5.6 | С переносом |
|---|---|
| Фатальные ошибки аллокатора | завершают воркер через `_exit()`, а не `longjmp()` |
| Состояние, которое ошибка оставляет следующему запросу | сбрасывается |
| Разбор multipart | хранит только те заголовки, которые использует |
| Session upload progress | выключен в коде |
| Исчерпание памяти | воркер сразу завершается, как и с официальным исправлением: shutdown-функции не выполняются, буферизованный вывод теряется, ошибка уходит в stderr (лог ошибок php-fpm или Apache) |

В ветке 5.6 у Remi Collet этот перенос есть с 17.11.2026 ([f98c3c2b](https://github.com/remicollet/php-src-security/tree/f98c3c2b5ffca6bed55e6d514307facdcfc35f78)), с
массивами-синглтонами `$_GET`, `$_POST` и `$_COOKIE` и сбросом `SG(callback_func)`,
которые наш второй патч добавлял к [pull request #32](https://github.com/remicollet/php-src-security/pull/32);
в `freebsd/5.6` это патч
[`backport-099-ghsa-w8hw-w9fx-j79w-bailout.patch`](freebsd/patches/5.6/backport-099-ghsa-w8hw-w9fx-j79w-bailout.patch)
серии, а [`backport-php2shell-ours.patch`](freebsd/patches/5.6/backport-php2shell-ours.patch)
поверх него несёт то, что сверх этого делали наши прежние два патча (`backport-php2shell-1.patch`,
`backport-php2shell-2-extra.patch`, до 20.11.2026).

**Исправления июля–октября 2026 в 5.6.** Большая их часть — патчи серии из ветки 5.6
Remi Collet, которая получила их 17.11.2026 ([NEWS коммита f98c3c2b](https://github.com/remicollet/php-src-security/blob/f98c3c2b5ffca6bed55e6d514307facdcfc35f78/NEWS)): pgsql (GHSA-7qpv-r5mr-78m4), phar tar
(GHSA-vc5h-9ppw-p5f3, GHSA-j3wh-g957-2m85), фильтры convert.* (GHSA-88hq-2827-7pg6), FPM
`listen.allowed_clients` (GHSA-62xp-839h-2637), имена в сертификатах OpenSSL
(GHSA-vvx9-73fr-5jjx, GHSA-xr7j-rvgx-xq5p), SOAP (GHSA-rgrp-mwpx-f6rm, GHSA-cj93-vc83-wgqv),
filter (GHSA-ch8v-r6jh-4vvr), учётные данные при редиректах (GHSA-fpwc-w8rq-cr92) и
усиление mysqlnd 2024 года (GHSA-h35g-vwh6-m678); наши переносы этих исправлений ушли
20.11.2026. Чего нет в его ветке, `freebsd/5.6` несёт нашими патчами, по патчу на
область в
[`freebsd/patches/5.6/`](freebsd/patches/5.6) (`backport-*.patch`, коммиты апстрима —
в строке `Origin:` каждого), с их тестами:

| Область (патч) | Что исправляет |
|---|---|
| [GD: GIF](freebsd/patches/5.6/backport-gd-gif-lzw.patch) | CVE-2026-9672: декодер GIF LZW встроенной libgd |
| [DatePeriod](freebsd/patches/5.6/backport-date-period.patch) | повторный `DatePeriod::__construct()` (утечка), аргументы, не инициализированные своим конструктором |
| [редиректы HTTP](freebsd/patches/5.6/backport-http-redirects.patch) | GH-11274: 307/308 сохраняют POST, поверх исправления GHSA-fpwc-w8rq-cr92 из серии ([`backport-114`](freebsd/patches/5.6/backport-114-ghsa-fpwc-w8rq-cr92-http.patch), из ветки Remi Collet) |

Не перенесено:

| Исправление | Почему нет |
|---|---|
| GHSA-9f67-6fw4-hpfp | только Windows |

Полное исправление GHSA-r6x9-5r99-36j7 (чтение за концом пакета в mysqlnd) — патч
[`backport-144-ghsa-r6x9-5r99-36j7-mysqlnd.patch`](freebsd/patches/5.6/backport-144-ghsa-r6x9-5r99-36j7-mysqlnd.patch)
серии (в ветке Remi Collet с 04.12.2026, 4b327540: перенос php-src 114dbb7, с 34 тестами на
поддельном сервере) поверх усиления 2024 года (GHSA-h35g-vwh6-m678, CVE-2024-8929,
[`backport-102`](freebsd/patches/5.6/backport-102-ghsa-h35g-vwh6-m678-mysqlnd.patch)); с ним —
исправление использования после освобождения результата openssl_sign() в phar
([`backport-142`](freebsd/patches/5.6/backport-142-phar-openssl-sign-uaf.patch), af3e7bb3). Наше
частичное исправление mysqlnd и наша часть phar ушли 04.12.2026; то, что наша проверка mysqlnd
делала сверх, идёт поверх него ([`backport-mysqlnd-overread-ours.patch`](freebsd/patches/5.6/backport-mysqlnd-overread-ours.patch)). Из исправлений этого времени alt-php56 5.6.40-135 от TuxCare (errata от 10.08.2026, например
[CLSA-2026:1786360064](https://errata.tuxcare.com/els_alt_php/el8/CLSA-2026-1786360064.html))
исправляет CVE-2026-9672, CVE-2026-17543 и CVE-2026-7260.

**Исправления 2025 года и мая 2026 в 5.6.** В ветке 5.6 у Remi Collet не было коммитов
с 22.11.2024 по 25.04.2026; 17.11.2026 она получила исправления для имён хостов
(GHSA-3cr5-j632-f35r), сетевых функций (GHSA-www2-q4fc-65wf), экранирования pgsql
(GHSA-hrwm-9436-5mv3) и SOAP (GHSA-85c2-q967-79q5, GHSA-453j-q27h-5p8x), а также части
исправлений заголовков ответа HTTP (GHSA-hgf5-96fm-v528) и getimagesize() — теперь это
патчи серии. В `freebsd/5.6` — наши переносы остального (04.11.2026), поверх них, с
тестами:

| Область (патч) | Что исправляет |
|---|---|
| [заголовки ответа HTTP](freebsd/patches/5.6/backport-http-response-headers.patch) | GHSA-v8xr-gpvj-cx9g (CVE-2025-1217): заголовки с переносом строки; GHSA-pcmh-g36c-qc44 (CVE-2025-1734): строки заголовков без двоеточия; GHSA-52jp-hrpf-2jff (CVE-2025-1861): `Location` обрезался до 1024 байт; GHSA-hgf5-96fm-v528 (CVE-2025-1736): терялся заголовок `Authorization` из URL; с проверками границ GH-23467 (CVE-2026-93682) и GH-23521 для относительного `Location` |
| [getimagesize()](freebsd/patches/5.6/backport-getimagesize.patch) | GHSA-3237-qqm7-mfv7 (CVE-2025-14177): память процесса в `$imageinfo` |
| [ctype](freebsd/patches/5.6/backport-unsigned-char-ctype.patch) | GHSA-m8rr-4c36-8gq4 (CVE-2026-7258): отрицательные значения в функциях ctype.h (libc FreeBSD их проверяет: для полноты) |
| [XML: тест](freebsd/patches/5.6/backport-xml-toffset-test.patch) | GHSA-wg4p-4hqh-c3g9: только тест, 5.6 не затронута |

Что меняется для скриптов:

| Где | Было | Стало |
|---|---|---|
| `file_get_contents()` и другие по `http://` | неправильная строка заголовка принималась как есть, заголовок с переносом обрезался | запрос завершается ошибкой (`HTTP invalid response format ...`), заголовок с переносом склеивается |
| `pg_escape_string()`, `pg_insert()` и родственные, `PDO::quote()` в pdo_pgsql | строка, недопустимая в кодировке клиента, уходила в запрос экранированной лишь частично | исключение, notice и `false`, `false` |
| `dns_get_record()`, `ip2long()` и другие сетевые функции | байт NUL обрезал аргумент | предупреждение и `NULL`; при аргументе не того типа в предупреждении «a valid path» вместо «string», как в 7.4 |
| `var_dump()` данных SOAP с href | объект, полученный по href, показывался с `&` | без `&`, как в PHP 7 |

Не затронуты, переносить нечего: GHSA-p3x9-6h7p-cgfc (CVE-2025-1219: 5.6 не берёт
кодировку из Content-Type потока libxml) и GHSA-h96m-rvf9-jgm2 (CVE-2025-14178:
`array_merge()` в 5.6 не складывает размеры заранее).

**Выпуск безопасности PHP 19.11.2026 в 5.6.** Его двенадцать исправлений — патчи серии
7.4 и 8.1 из веток Remi Collet (его коммиты от 17.11.2026, выложены 19.11.2026), а с ними и
исправление GH-12705, которое `freebsd/7.4` нёс бэкпортом (исправление CVE-2024-11235 он
убрал из 7.4 и 8.1 20.11.2026: оно касается только 8.3 и новее); его ветка 5.6 получила десять
из них 17.11.2026 ([NEWS коммита f98c3c2b](https://github.com/remicollet/php-src-security/blob/f98c3c2b5ffca6bed55e6d514307facdcfc35f78/NEWS)), теперь это патчи серии 5.6, — все, кроме
GHSA-mmf9-xm3v-hg2x и защиты GHSA-658j-r8rw-q6mx. Поэтому `freebsd/5.6` несёт наш перенос этих двух
исправлений PHP 8.2.36 (коммиты php-src — в строке `Origin:`
каждого патча), в `backport-zz-ghsa-*.patch`: `zz` — чтобы они шли после остальных
бэкпортов, код которых часть из них меняет. Это код с поправками под 5.6 (как именно —
в строке `Description:`), без тестов: им нужен PHP 8; каждый пропускается сам, когда то
же изменение будет в патче серии. Одну часть GHSA-658j-r8rw-q6mx Remi в 7.4 и
8.1 не переносит («Default change only»): Error при смене настройки сессии во время
работы, пока включён `session.upload_progress.enabled`, как в PHP 8.2 и новее.
`freebsd/7.4` и `freebsd/8.1` добавляют её поверх его бэкпорта,
[7.4](freebsd/patches/7.4/backport-zz-ghsa-658j-r8rw-q6mx-runtime.patch) и
[8.1](freebsd/patches/8.1/backport-zz-ghsa-658j-r8rw-q6mx-runtime.patch) (с его
тестом). Его исправление GHSA-3mg3-cr28-46gc в 5.6 и 7.4 экранирует пять полей
страницы статуса FPM только для страниц HTML и XML (json в 5.6 и 7.4 бывает отдельным
модулем, FPM его вызвать не может); `freebsd/5.6` и `freebsd/7.4` экранируют их и на
странице JSON, как 8.x,
[5.6](freebsd/patches/5.6/backport-zz-ghsa-3mg3-cr28-46gc-json.patch) и
[7.4](freebsd/patches/7.4/backport-zz-ghsa-3mg3-cr28-46gc-json.patch).

| Уязвимость | Исправляет | Патчи |
|---|---|---|
| GHSA-5j3f-64r7-f564 (CVE-2026-129538) | CGI: выход за начало PATH_INFO в `init_request_info()` | [5.6: `129`](freebsd/patches/5.6/backport-129-ghsa-5j3f-64r7-f564-cgi.patch) |
| GHSA-gr4f-wgx5-jpfv (CVE-2026-129496) | журнал ошибок: обращение к освобождённому кэшу часовых поясов вне запроса | [5.6: `133`](freebsd/patches/5.6/backport-133-ghsa-gr4f-wgx5-jpfv-date.patch) |
| GHSA-qc49-hpvq-g2w6 (CVE-2026-129289) | FastCGI: непрочитанное тело запроса принималось за следующий запрос | [5.6: `131`](freebsd/patches/5.6/backport-131-ghsa-qc49-hpvq-g2w6-sapi.patch) |
| GHSA-3mg3-cr28-46gc (CVE-2026-129292) | FPM: метод, пользователь и скрипт без экранирования на странице статуса (XSS) | [5.6: `130`](freebsd/patches/5.6/backport-130-ghsa-3mg3-cr28-46gc-fpm.patch), [5.6](freebsd/patches/5.6/backport-zz-ghsa-3mg3-cr28-46gc-json.patch) и [7.4](freebsd/patches/7.4/backport-zz-ghsa-3mg3-cr28-46gc-json.patch) (страница JSON) |
| GHSA-jm4m-qfqx-967m (CVE-2026-129291) | FPM: канал stdio рабочего процесса закрывался дважды | [5.6: `137`](freebsd/patches/5.6/backport-137-ghsa-jm4m-qfqx-967m-fpm.patch) |
| GHSA-68fq-fh7h-f8gr (CVE-2026-128090) | phar: подпись без ключа принималась там, где `.pubkey` требует OpenSSL | [5.6: `128`](freebsd/patches/5.6/backport-128-ghsa-68fq-fh7h-f8gr-phar.patch) |
| GHSA-fm2m-fjf5-v3cp (CVE-2026-126714) | файлы сессий: прерванная запись оставляла смесь двух сессий | [5.6: `134`](freebsd/patches/5.6/backport-134-ghsa-fm2m-fjf5-v3cp-session.patch) |
| GHSA-658j-r8rw-q6mx (CVE-2026-115560) | прогресс загрузки сессий: выключен по умолчанию, настройки сессий при нём не меняются во время работы | [5.6: `135`](freebsd/patches/5.6/backport-135-ghsa-658j-r8rw-q6mx-session.patch) и [наш](freebsd/patches/5.6/backport-zz-ghsa-658j-r8rw-q6mx.patch) (защита) |
| GHSA-q23r-hr55-xmpg (CVE-2026-15353) | SOAP: чтение за границей при пустом `arraySize` | [5.6: `127`](freebsd/patches/5.6/backport-127-ghsa-q23r-hr55-xmpg-soap.patch) |
| GHSA-4646-p932-gw34 (CVE-2026-129506) | SOAP: DTD освобождалась, пока её сущности ещё использовались | [5.6: `132`](freebsd/patches/5.6/backport-132-ghsa-4646-p932-gw34-soap.patch) |
| GHSA-f6gg-rchx-xw8j (CVE-2026-128064) | `HTTPS://` и `FTPS://` заглавными шли открытым текстом | [5.6: `136`](freebsd/patches/5.6/backport-136-ghsa-f6gg-rchx-xw8j-http.patch) |
| GHSA-mmf9-xm3v-hg2x (CVE-2026-127960) | HTTP: заголовок из многих свёрнутых строк склеивался за квадратичное время | [5.6](freebsd/patches/5.6/backport-zz-ghsa-mmf9-xm3v-hg2x.patch) |

Что меняется для скриптов: `session.upload_progress.enabled` по умолчанию выключен
(включён только там, где его включает php.ini), а пока он включён, `ini_set()`
настроек сессий не проходит; `HTTPS://` и `FTPS://` заглавными идут по TLS, как и
строчными.

**Исправления, которые несут дистрибутивы (13.11.2026).** По разбору патчей Debian,
Ondřej Surý, Ubuntu, Fedora и Red Hat, openSUSE и SUSE, Gentoo, pkgsrc, Alpine, MacPorts
и RPM Remi Collet к этим веткам: то, что у них есть, а в ветках нет, там, где это касается
серверов FreeBSD. Источник каждого патча — в его строке `Origin:`:

| Ветка | Патч | Что исправляет |
|---|---|---|
| 5.6, 7.4 | `backport-openssl3-unexpected-eof.patch` | bug #79589: с OpenSSL 3 собеседник TLS, закрывший соединение без close_notify, ронял `https://`, `ssl://` и SoapClient с «unexpected eof while reading»; поведение OpenSSL 1.1.1, как в 8.1 и новее |
| 5.6, 7.4, 8.1 | `backport-xml-libxml213-entities.patch` | GH-14834: с libxml2 2.13 и новее ext/xml отдавал сущности из значений атрибутов обработчику по умолчанию как текст |
| 5.6 | `backport-dns-empty-record.patch` | CVE-2019-9022: `dns_get_record()` и запись DNS без данных |
| 5.6 | `backport-dns-res-ndestroy.patch` | `dns_get_record()`, `checkdnsrr()`, `getmxrr()` на каждом вызове теряли состояние резолвера FreeBSD (`res_ndestroy()`, как в PHP 7) |
| 5.6 | `backport-zip-empty-file.patch` | bug #79296: `ZipArchive::open()` пустого файла с libzip 1.6 и новее |
| 5.6 | `backport-mysqlnd-free-result.patch` | bug #69899: `$stmt->close()` после `free_result()` на закрытом соединении ронял процесс |
| 5.6 | `backport-fileinfo-libmagic.patch` | встроенный libmagic 5.17: CVE-2019-18218 и шесть исправлений file 5.30 и 5.31 для подделанных файлов |
| 5.6 | `backport-disabled-class-properties.patch` | bug #77494: чтение свойства класса из `disable_classes` роняло процесс |
| 5.6 | [`files/patch-ssh2-0.13`](https://github.com/azsupport/ports/blob/main/security/php56-ssh2/files/patch-ssh2-0.13) порта `security/php56-ssh2` azsupport/ports | `ssh2.sftp://$sftp/...` с ресурсом в адресе (PHP 5.6.28 и новее) |
| 8.2 | `backport-separate-live-range.patch` | CVE-2024-11235: обращение к освобождённой памяти при `??=` на свойстве результата вызова (апстрим исправил только 8.3.19 и 8.4.5; Remi Collet взял его в 7.4 и 8.1 02.11.2026 и убрал 20.11.2026: оно касается только 8.3 и новее) |
| 8.1, 8.2 | `backport-fpm-scoreboard-readers.patch` | GH-13437: страница статуса php-fpm под нагрузкой, «scoreboard: failed to lock (already locked)» |
| 8.1 | `backport-gd-font-uninitialized.patch` | GH-13082: функции gd со шрифтом `imageloadfont()` брали неинициализированное значение |
| 5.6 (PCRE 8.45), 7.4–8.6 (PCRE2 10.49) | [`freebsd/pcre/`](freebsd/pcre) | см. [Встроенная PCRE](#встроенная-pcre) |

Не взято: bug #76846 в 5.6 (функция завершения после предела памяти роняла процесс): с
CVE-2026-109618 ветка завершает процесс на пределе памяти (`_exit()`), и функции
завершения после него не выполняются. GH-13437 в 7.4: её страница статуса сама берёт
блокировку табло и отвечает 503 «Server busy», пока воркер его обновляет; код этой ошибки
(`fpm_scoreboard_copy()`) появился в 8.0.

**Исправления, которых ещё нет ни в одном выпуске (19.12.2026).** Дыры, которые апстрим
этих веток в выпуске ещё не закрыл; источник каждого патча — в его строке `Origin:`:

| Ветка | Патч | Что исправляет |
|---|---|---|
| 7.4, 8.1–8.6 | `backport-mysqlnd-greet-scramble.patch` | mysqlnd: приветствие сервера, вторая часть scramble. php-src закрыл чтение за границей 17.12.2026 (GHSA-588p-2r25-9crr, CVE-2026-151083: PHP 8.2.37, 8.3.38, 8.4.29, 8.5.14, 8.6.1; в серии 7.4 и 8.1 есть, из веток Remi Collet) проверкой 12 байт; наша граница поверх неё считает и 0x0 после них, как в [pull request 26018](https://github.com/php/php-src/pull/26018) php-src (открыт): приветствие без этого 0x0, которого MySQL и MariaDB не шлют, отклоняется как короткое, а не принимается за приветствие сервера 4.1–5.1; два теста с поддельным сервером |
| 5.6 | `backport-zz-soap-gh25628-dtd-node.patch` | SOAP, GH-25628: DTD, которое фикс GHSA-4646-p932-gw34 оставляет в документе, принималось за элемент, по имени которого оно названо (Envelope запроса, WSDL, схема); php-src [7d0baa8ae0](https://github.com/php/php-src/commit/7d0baa8ae035620eee1b1f6187b3668cbfa3ac62) от 30.11.2026, в PHP 8.2.37, 8.3.38, 8.4.29, 8.5.14 и 8.6.1 от 17.12.2026 (там патча больше нет), в серии 7.4 и 8.1 есть (из веток Remi Collet), в его 5.6 нет |
| 5.6 | `backport-rename-exdev-eperm-ours.patch` | поверх bug #77630 так, как его несёт патч `backport-008` серии (0c78ce21f9 Remi): `rename()` между файловыми системами срывался, когда `chown()` или `chmod()` копии отказывали с EPERM (процесс не от root, исходный файл группы, в которую он не входит), и шёл дальше при остальных ошибках — наоборот против php-src; условия php-src (14.12.2026) |

**Коммиты.** Каждая ветка — это апстрим плюс такие коммиты, в таком порядке:

| # | Коммит | Что делает |
|---|---|---|
| 1 | **Apply curated FreeBSD ports patches** | те патчи `lang/phpXY` из [коллекции портов FreeBSD](https://github.com/freebsd/freebsd-ports), которые здесь важны ([ниже](#патчи-портов-freebsd-что-применено-и-что-нет)), — файлами с описанием и строкой происхождения в [`freebsd/patches/`](freebsd/patches). Тот же коммит удаляет каталог `.github/` апстрима, чтобы собственный CI php-src не запускался в этом форке (в тарболах релизов его и так нет) |
| 2 | **Apply build compatibility patches** | во всех ветках — имя файла модуля Apache (`libphpXY.so`), в 5.6 и 7.4 ещё и изменения, с которыми старая ветка собирается и работает на современной FreeBSD: [Патчи совместимости сборки](#патчи-совместимости-сборки) |
| 3 | **Backport security fixes** | 5.6, 7.4 и 8.1 — исправления, вышедшие после их последнего релиза (нумерованная серия, у каждого патча его источник), и наши; остальные версии — только пока такие есть (сейчас 8.2–8.6): [Бэкпорты](#бэкпорты) |
| 4 | **Bundle curl** | curl в `ext/curl/libcurl` и его библиотеки в `ext/curl/deps`, встраиваются в PHP с `--with-curl=bundled`: [Встроенный curl](#встроенный-curl) |
| 5 | **Bundle PCRE** | новейшая PCRE2 (5.6: PCRE 8.45) вместо той, что встроена в апстриме: [Встроенная PCRE](#встроенная-pcre) |
| 6 | **Add the build options of this fork** | встроенный OPcache и запрет загрузки расширений, выключены, пока не заданы в configure: [Встроенный OPcache и запрет загрузки расширений](#встроенный-opcache-и-запрет-загрузки-расширений) |
| 7 | **Show the build id in the `php -v` banner** | дата сборки и коммит апстрима в `php -v` (ниже) |
| 8 | **README: describe the freebsd/X.Y branch** | блок заметок поверх исходного README с точным коммитом апстрима (строка `Upstream-Commit:`) и списками применённых и не применённых патчей портов; в заметках релиза — те же списки |

Id сборки:

| Где | Что показывает |
|---|---|
| `php -v` | `PHP 7.4.33 (cli) (built: ...) (fork: 261021-fbsd-802c2107)`: новый макрос `PHP_FORK_BUILD` дописывается в баннер склейкой строковых литералов C |
| `PHP_VERSION` | остаётся чистой версией апстрима `7.4.33`, поэтому `phpversion()`, `version_compare()` и разборщики `PHP x.y.z` не сбиваются |
| SAPI | в 8.2+ баннер общий для всех SAPI (`php -v`, `php-fpm -v`); в 5.6/7.4 это баннер CLI |
| `phpinfo()` | показывает чистую версию, без id сборки |

**Зеркала.**

| Что зеркалируется | Как |
|---|---|
| Ветки Remi Collet | под исходными именами (`PHP-5.6-security-backports-openssl11`, `PHP-7.4-security-backports`, `PHP-8.1-security-backports`) — такими, какими были, пока 5.6, 7.4 и 8.1 шли от них (до 16.12.2026); больше не обновляются: его ветки теперь — источник патчей ([`freebsd/remi.conf`](freebsd/remi.conf)) |
| Теги релизов | `php-5.6.40`, `php-7.4.33`, `php-8.1.34`, `php-8.2.34`, `php-8.3.35` и `php-8.4.26`, один раз 21.10.2026. Более новые официальные теги не зеркалируются, потому что их push запустил бы здесь CI php-src, который срабатывает на теги, но их полная история входит в ветки `freebsd/8.x` |

### Патчи портов FreeBSD: что применено и что нет

Применяются только патчи, которые важны для монолитной сборки на FreeBSD:

| Файл порта | PHP | Что делает |
|---|---|---|
| `sapi/fpm/config.m4` | 5.6–8.3 | FPM узнаёт очередь listen через `SO_LISTENQLEN`; в `struct tcp_info` FreeBSD нет полей Linux |
| `sapi/apache2handler/config.m4` | все | `make install` ставит модуль Apache, не меняя `httpd.conf` (без `apxs -a`), что важно на серверах с несколькими сборками PHP (а наш `compat-apache-module-name.patch` называет файл по версии, ниже) |
| `build/Makefile.global` (`Makefile.global` в 5.6) | все | `make test` не останавливается, если загруженный `php.ini` пуст или в каталоге сканирования нет файлов `.ini` (BSD make выполняет рецепт через `sh -e`) |
| `sapi/fpm/www.conf.in` | 7.4+ | поясняет, что адреса IPv4-mapped на FreeBSD по умолчанию выключены |
| `TSRM/TSRM.c` | 8.1+ | без ассемблера TLS для Linux aarch64 на FreeBSD (на amd64 ни на что не влияет) |
| `ext/pcre/php_pcre.h` | 8.4 | с `--with-external-pcre` системный `<pcre2.h>` подключается так же, как в порту; со встроенной PCRE ни на что не влияет |
| `Zend/zend.h` | 5.6 | без `alloca()` в потокобезопасных (ZTS) сборках на FreeBSD; на сборки без ZTS не влияет |
| `Zend/zend_compile.h`, `Zend/zend_execute.h`, `Zend/zend_list.[ch]` | 5.6 | макросы с арифметикой указателей превращены во встраиваемые функции (без неопределённого поведения, которое новый clang компилирует неверно) и 64-битные id списка ресурсов |
| `ext/hash/xxhash/xxhash.h` | 8.1+ | xxHash на PowerPC с VSX и на s390x (`altivec.h` и `s390intrin.h` без утечки их макросов `bool`, `vector` и `pixel`), как в xxHash апстрима; на amd64 ни на что не влияет, наложен, чтобы патчи порта были полными (aZ, 09.11.2026) |
| `TSRM/threads.m4` | 5.6 | проверка pthreads в configure проходит, не создавая поток (для сред сборки, где его не создать); на FreeBSD итог тот же; наложен по той же причине |

Не применены, по видам:

| Файлы порта | Почему нет |
|---|---|
| `configure.ac` / `configure.in`, `acinclude.m4`, `ext/mysqli/*`, `ext/zlib/config0.m4`, `ext/standard/image.c`, `php_session.h` | раздельная упаковка портов, где каждое расширение — отдельный пакет; `configure.ac` / `configure.in` подключают `ext/php_config.h`, который создаёт только Makefile портов, так что ручная сборка упала бы, и задают `include_path` PEAR портов (остальные их куски здесь ни на что не влияют; 7.4, 8.1, 8.2 и 8.3 берут кусок `ifunc` из `configure.ac` порта 8.3 [патчем совместимости](#патчи-совместимости-сборки)) |
| `sljit` для PowerPC | уже есть в PCRE2 10.49, которую вкладывает форк ([Встроенная PCRE](#встроенная-pcre)) |
| `ext/openssl/openssl.c` (8.4) | для LibreSSL |
| `sapi/apache2filter/config.m4` (5.6) | экспериментальный SAPI apache2filter не используется; apache2handler получает то же изменение |
| `php-fpm.in`, `php_fpm.in` | скрипты rc.d портов |

Точный список для каждой версии, по строке на файл порта с причиной, — в
`freebsd/patches/<версия>/SKIPPED`, в README ветки и в заметках релиза.

## Сборка на FreeBSD из тарбола релиза

| Релиз | Что это |
|---|---|
| `freebsd-<версия>-latest` | всегда новейший тарбол ветки |
| `freebsd-<версия>-<ГГММДД>-<коммит>` | датированные релизы, сохраняются (до 07.12.2026: `<ГГГГММДД>`) |

Тарбол распаковывается в каталог с датой и коммитом апстрима, например
`php-7.4.33-fbsd-261021-802c2107/`, и PHP из него показывает то же в баннере `php -v`:
`PHP 7.4.33 (cli) (built: ...) (fork: 261021-fbsd-802c2107)`. Сама версия остаётся
`7.4.33`. У тарболов, выпущенных до появления этого (21.10.2026), `(fork: ...)` в
баннере нет.

Каждый блок ниже пересобирает одну версию с опциями PHP, установленного в
`/usr/local/phpXY`: скачивает и проверяет новейший тарбол, распаковывает его в `/root`,
пишет `config.installed.sh` скриптом [`tools/config-check.sh`](tools/config-check.sh),
затем конфигурирует, собирает и ставит. Пакеты ставятся вместо этого в `/usr/local`,
как пакеты портов: готовые — из [репозитория azbsd](#пакеты-репозиторий-azbsd) (ядро
`phpXY` и по пакету на модуль), или `phpXY-static`, собранный с опциями установленного
PHP скриптом [`azbsd-ports.sh`](#azbsd-portssh-пакеты-и-что-войдёт-в-php).

- Расширений PECL (redis, memcached, igbinary, imagick, swoole, …) в тарболе нет: если
  они встроены в установленный PHP или вы добавляете их опции
  (`sh config.installed.sh --enable-redis`), `config.installed.sh` запускает `pecl.sh`, который
  качает их из [azsupport/ports](https://github.com/azsupport/ports) в `ext/` и делает
  `configure` заново через `./buildconf`: для этого нужен autoconf (`pkg install autoconf`),
  и сборка останавливается с причиной, если какое-то взять не удалось ([Расширения PECL](#расширения-pecl)).
  Без них, как и раньше, хватает компилятора C и `make`.
- Вставляйте блок как есть: команды работают и в `sh`, и в `csh`, а комментариев в них
  нет нарочно — интерактивный csh не считает `#` комментарием.
- Если PHP стоит в другом месте (например, `/usr/local/php5640`), поменяйте префикс в
  строке `config-check.sh` и в последней строке.
- После сборки перезапустите Apache или php-fpm, чтобы ни один воркер не остался на
  старом бинарнике.

Модуль Apache ставится в `/usr/local/libexec/apache24/` как `libphpXY.so`
(`libphp86.so`, `libphp85.so`, `libphp84.so`, … `libphp74.so`, `libphp56.so`), а не как `libphp.so`,
`libphp7.so` или `libphp5.so`, — чтобы сборки разных версий не затирали друг друга.
`make install` не правит `httpd.conf`: после первой такой установки направьте строку
`LoadModule` на новый файл, иначе Apache продолжит грузить старый:

| Версия | Строка `LoadModule` |
|---|---|
| 8.1–8.6 | `LoadModule php_module libexec/apache24/libphp86.so` (`libphp85.so`, `libphp84.so`, `libphp83.so`, `libphp82.so`, `libphp81.so`) |
| 7.4 | `LoadModule php7_module libexec/apache24/libphp74.so` |
| 5.6 | `LoadModule php5_module libexec/apache24/libphp56.so` |

Один Apache грузит один модуль PHP.

### PHP 8.6

```sh
cd /root
fetch https://github.com/azsupport/php-src/releases/download/freebsd-8.6-latest/php-8.6-fbsd-latest.tar.xz
fetch https://github.com/azsupport/php-src/releases/download/freebsd-8.6-latest/php-8.6-fbsd-latest.tar.xz.sha256
sha256 -c `cut -d' ' -f1 php-8.6-fbsd-latest.tar.xz.sha256` php-8.6-fbsd-latest.tar.xz
tar xf php-8.6-fbsd-latest.tar.xz
cd /root/`tar tf php-8.6-fbsd-latest.tar.xz | head -1`
fetch https://raw.githubusercontent.com/azsupport/php-src/master/tools/config-check.sh
fetch https://raw.githubusercontent.com/azsupport/php-src/master/tools/pecl.sh
sh config-check.sh /usr/local/php86
sh config.installed.sh
make -j`sysctl -n hw.ncpu`
make install
/usr/local/php86/bin/php -v
```

### PHP 8.5

```sh
cd /root
fetch https://github.com/azsupport/php-src/releases/download/freebsd-8.5-latest/php-8.5-fbsd-latest.tar.xz
fetch https://github.com/azsupport/php-src/releases/download/freebsd-8.5-latest/php-8.5-fbsd-latest.tar.xz.sha256
sha256 -c `cut -d' ' -f1 php-8.5-fbsd-latest.tar.xz.sha256` php-8.5-fbsd-latest.tar.xz
tar xf php-8.5-fbsd-latest.tar.xz
cd /root/`tar tf php-8.5-fbsd-latest.tar.xz | head -1`
fetch https://raw.githubusercontent.com/azsupport/php-src/master/tools/config-check.sh
fetch https://raw.githubusercontent.com/azsupport/php-src/master/tools/pecl.sh
sh config-check.sh /usr/local/php85
sh config.installed.sh
make -j`sysctl -n hw.ncpu`
make install
/usr/local/php85/bin/php -v
```

### PHP 8.4

```sh
cd /root
fetch https://github.com/azsupport/php-src/releases/download/freebsd-8.4-latest/php-8.4-fbsd-latest.tar.xz
fetch https://github.com/azsupport/php-src/releases/download/freebsd-8.4-latest/php-8.4-fbsd-latest.tar.xz.sha256
sha256 -c `cut -d' ' -f1 php-8.4-fbsd-latest.tar.xz.sha256` php-8.4-fbsd-latest.tar.xz
tar xf php-8.4-fbsd-latest.tar.xz
cd /root/`tar tf php-8.4-fbsd-latest.tar.xz | head -1`
fetch https://raw.githubusercontent.com/azsupport/php-src/master/tools/config-check.sh
fetch https://raw.githubusercontent.com/azsupport/php-src/master/tools/pecl.sh
sh config-check.sh /usr/local/php84
sh config.installed.sh
make -j`sysctl -n hw.ncpu`
make install
/usr/local/php84/bin/php -v
```

### PHP 8.3

```sh
cd /root
fetch https://github.com/azsupport/php-src/releases/download/freebsd-8.3-latest/php-8.3-fbsd-latest.tar.xz
fetch https://github.com/azsupport/php-src/releases/download/freebsd-8.3-latest/php-8.3-fbsd-latest.tar.xz.sha256
sha256 -c `cut -d' ' -f1 php-8.3-fbsd-latest.tar.xz.sha256` php-8.3-fbsd-latest.tar.xz
tar xf php-8.3-fbsd-latest.tar.xz
cd /root/`tar tf php-8.3-fbsd-latest.tar.xz | head -1`
fetch https://raw.githubusercontent.com/azsupport/php-src/master/tools/config-check.sh
fetch https://raw.githubusercontent.com/azsupport/php-src/master/tools/pecl.sh
sh config-check.sh /usr/local/php83
sh config.installed.sh
make -j`sysctl -n hw.ncpu`
make install
/usr/local/php83/bin/php -v
```

### PHP 8.2

```sh
cd /root
fetch https://github.com/azsupport/php-src/releases/download/freebsd-8.2-latest/php-8.2-fbsd-latest.tar.xz
fetch https://github.com/azsupport/php-src/releases/download/freebsd-8.2-latest/php-8.2-fbsd-latest.tar.xz.sha256
sha256 -c `cut -d' ' -f1 php-8.2-fbsd-latest.tar.xz.sha256` php-8.2-fbsd-latest.tar.xz
tar xf php-8.2-fbsd-latest.tar.xz
cd /root/`tar tf php-8.2-fbsd-latest.tar.xz | head -1`
fetch https://raw.githubusercontent.com/azsupport/php-src/master/tools/config-check.sh
fetch https://raw.githubusercontent.com/azsupport/php-src/master/tools/pecl.sh
sh config-check.sh /usr/local/php82
sh config.installed.sh
make -j`sysctl -n hw.ncpu`
make install
/usr/local/php82/bin/php -v
```

### PHP 8.1

```sh
cd /root
fetch https://github.com/azsupport/php-src/releases/download/freebsd-8.1-latest/php-8.1-fbsd-latest.tar.xz
fetch https://github.com/azsupport/php-src/releases/download/freebsd-8.1-latest/php-8.1-fbsd-latest.tar.xz.sha256
sha256 -c `cut -d' ' -f1 php-8.1-fbsd-latest.tar.xz.sha256` php-8.1-fbsd-latest.tar.xz
tar xf php-8.1-fbsd-latest.tar.xz
cd /root/`tar tf php-8.1-fbsd-latest.tar.xz | head -1`
fetch https://raw.githubusercontent.com/azsupport/php-src/master/tools/config-check.sh
fetch https://raw.githubusercontent.com/azsupport/php-src/master/tools/pecl.sh
sh config-check.sh /usr/local/php81
sh config.installed.sh
make -j`sysctl -n hw.ncpu`
make install
/usr/local/php81/bin/php -v
```

### PHP 7.4

```sh
cd /root
fetch https://github.com/azsupport/php-src/releases/download/freebsd-7.4-latest/php-7.4-fbsd-latest.tar.xz
fetch https://github.com/azsupport/php-src/releases/download/freebsd-7.4-latest/php-7.4-fbsd-latest.tar.xz.sha256
sha256 -c `cut -d' ' -f1 php-7.4-fbsd-latest.tar.xz.sha256` php-7.4-fbsd-latest.tar.xz
tar xf php-7.4-fbsd-latest.tar.xz
cd /root/`tar tf php-7.4-fbsd-latest.tar.xz | head -1`
fetch https://raw.githubusercontent.com/azsupport/php-src/master/tools/config-check.sh
fetch https://raw.githubusercontent.com/azsupport/php-src/master/tools/pecl.sh
sh config-check.sh /usr/local/php74
sh config.installed.sh
make -j`sysctl -n hw.ncpu`
make install
/usr/local/php74/bin/php -v
```

### PHP 5.6

```sh
cd /root
fetch https://github.com/azsupport/php-src/releases/download/freebsd-5.6-latest/php-5.6-fbsd-latest.tar.xz
fetch https://github.com/azsupport/php-src/releases/download/freebsd-5.6-latest/php-5.6-fbsd-latest.tar.xz.sha256
sha256 -c `cut -d' ' -f1 php-5.6-fbsd-latest.tar.xz.sha256` php-5.6-fbsd-latest.tar.xz
tar xf php-5.6-fbsd-latest.tar.xz
cd /root/`tar tf php-5.6-fbsd-latest.tar.xz | head -1`
fetch https://raw.githubusercontent.com/azsupport/php-src/master/tools/config-check.sh
fetch https://raw.githubusercontent.com/azsupport/php-src/master/tools/pecl.sh
sh config-check.sh /usr/local/php56
sh config.installed.sh
make -j`sysctl -n hw.ncpu`
make install
/usr/local/php56/bin/php -v
```

Для 5.6 на FreeBSD 14 и 15 опции `--with-mcrypt=/usr/local` нужен пакет `libmcrypt`
(`--with-pcre-regex=/usr/local` со встроенной PCRE 8.45 не пишется, см.
[Встроенная PCRE](#встроенная-pcre)); FreeType находится через `pkg-config` (в пакете
`freetype2` больше нет `freetype-config`).

Для 5.6 `config-check.sh` и `azbsd-ports.sh` добавляют ещё `--enable-zend-signals`
(с PHP 7.1 включено по умолчанию, в 5.6 было выключено): сигнал, например таймаут
`max_execution_time`, тогда ждёт, пока менеджер памяти выйдет из критического участка,
а не врывается в него с фатальной ошибкой. Тесты PHP 5.6 дают с ней тот же результат,
что и без неё (тестовые сборки 29.10.2026). Без неё:
`sh config.installed.sh --disable-zend-signals`.

**Что делает [`config-check.sh`](tools/config-check.sh):**

| Случай | Что делает скрипт |
|---|---|
| Его аргумент | каталог установки (`/usr/local/php82`): скрипт запускает из него `bin/php` (или `sbin/php-fpm`, `bin/php-cgi`); подойдёт и путь к одному из этих бинарников |
| Опции | из установленного PHP (`php -n -i`, строка Configure Command), никогда не из `config.nice` вслепую: `config.nice` может остаться от запуска configure, который так и не был установлен |
| Старый `config.nice` | сравнивается с этими опциями. Скрипт находит его сам: `/root/php-<установленная версия>/config.nice` или новейший `/root/php-<установленная версия>-fbsd-*/config.nice` от прошлой сборки этого форка; другой можно указать вторым аргументом (`sh config-check.sh /usr/local/php74 /root/php-7.4.33/config.nice`) |
| Кавычки PHP 5.6 | 5.6 записывает опции с пробелами в сломанных кавычках (`'CFLAGS=-O3 '-pipe' ...''`): скрипт читает их так, как прочитал бы shell, — одной опцией |
| Бинарник не запускается | опции берутся из `php-config --configure-options`, а он печатает их совсем без кавычек, так что `CFLAGS=-O3 -pipe ...` распадается на отдельные слова: скрипт возвращает слова после `ИМЯ=значение` в его значение |
| PHP из пакетов | `lang/phpXY`, `phpXY-*`, модуль Apache (`mod_phpXY` FreeBSD, `apache24-phpXY` azbsd): `sh config-check.sh --pkg` (или `--pkg php74`, если пакетами стоит несколько версий PHP) пишет `config.installed.sh` для сборки в раскладке пакетов `azbsd-ports.sh` (`/usr/local`, `bin/php74`, `etc/php74`): по опции на каждый установленный пакет расширения плюс опции порта `phpXY`, `CFLAGS` и `CPUTYPE` из `/etc/make.conf`. Он перечисляет то, что не переносит (пакеты PECL, утилиты), и печатает строку `pkg set -A 0`, которая сохранит библиотеки, когда пакеты потом удалят |
| Пакеты расширений PECL | сохраняют то, с чем были собраны, — как показывает `php --ri` PHP из пакетов: lz4 и zstd для redis (в `databases/php-redis` включены по умолчанию), SASL, сериализатор JSON и `MemcachedServer` для memcached (умолчания порта `databases/pecl-memcached`), igbinary, хуки swoole |
| Стоит модуль Apache (`mod_phpXY`, `apache24-phpXY`) | одна сборка делает только один модуль SAPI (`./configure`: «You can build only one SAPI module»), а порты собирают модуль Apache (`www/mod_phpXY`) и embed-библиотеку (опция `EMBED` у `phpXY`, `libphp7.so` в `/usr/local/lib`) отдельно: скрипт оставляет модуль Apache, опускает `--enable-embed` и говорит, линкуется ли с embed-библиотекой какой-нибудь пакет (`pkg shlib -R libphp7.so`) |

Окружение одинаково для каждой сборки PHP, что бы ни было у старой:

```
CFLAGS='-O3 -pipe -march=<CPUTYPE из /etc/make.conf> -fstack-protector-strong -fno-strict-aliasing'
CXXFLAGS='-O3 -pipe -march=<CPUTYPE из /etc/make.conf> -fstack-protector-strong -fno-strict-aliasing'
LIBS='-lpthread'
```

| Переменная или опция | Правило |
|---|---|
| `LDFLAGS` | нет: clang не нужен `-fstack-protector` при линковке; статические библиотеки `/usr/local/azbsd/static` (`azbsd`) добавляют свои |
| `-std=c++17` | в `CXXFLAGS` только для intl в PHP 7.4 и новее, когда `c++` по умолчанию берёт более старый стандарт: clang 16 и новее (FreeBSD 13.3 и новее) и так берёт C++17, а PHP 8.1 и новее сам выбирает его для ICU 74 и новее |
| `-march` | всегда из `/etc/make.conf` сервера, на котором работает скрипт (`CPUTYPE` или `-march=` в его `CFLAGS`; без них — никакого): `-march` из `config.nice`, скопированного с сервера с другим процессором, не переносится. Если процессору не хватает того, что нужно этому `-march` (`x86-64-v4` нужен AVX-512, `x86-64-v3` — AVX2), скрипт предупреждает: PHP с ним остановился бы там с `Illegal instruction` |
| `--build` | называет нашу сборку и систему, на которой она собрана, по образцу портов `amd64-portbld-freebsd15.1`: `amd64-srcbld-freebsd15.1`; `build_alias` убирается |
| Отбрасываются и перечисляются в отчёте | строки `CFLAGS`, `CXXFLAGS`, `LDFLAGS`, `LIBS`, `CPPFLAGS`, `CC`, `CXX` и `CPP` старого `config.nice` и каждая опция `ИМЯ=значение` установленной сборки (окружение её запуска configure, которое записывает autoconf: PHP 5.6 держит там `CFLAGS` и подобные, порты оставляют `CC=cc`, `CPP=cpp`, `PKG_CONFIG`, `LDFLAGS=-fstack-protector`) |
| Переносятся | остальные строки окружения `config.nice` (`PKG_CONFIG_PATH`, `OPENSSL_CFLAGS`, …) |

Собрать прямо из ветки тоже можно, но тогда нужны autoconf, bison и re2c (сначала
`./buildconf --force`).

### azbsd-ports.sh: пакеты и что войдёт в PHP

[`tools/azbsd-ports.sh`](tools/azbsd-ports.sh) самостоятелен: скачанный на сервер сам по себе,
он берёт исходники PHP из релиза `freebsd-<версия>-latest` этого форка (с проверкой
SHA-256), а пакеты — из [репозитория azbsd](#пакеты-репозиторий-azbsd):

```sh
fetch https://github.com/azsupport/php-src/releases/download/azbsd-ports/azbsd-ports.sh
sh azbsd-ports.sh
```

Эта копия (релиз `azbsd-ports`, его делает [`azbsd-ports.yml`](.github/workflows/azbsd-ports.yml) при
каждом изменении скрипта) показывает свою версию в верхней строке каждого экрана и по
`sh azbsd-ports.sh --version`: ревизию (число коммитов, которые его меняли), последний из этих
коммитов и его дату, например `r58 163d3c28d 04.11.2026 22:30`. Запущенный так (без
версии и не в дереве исходников PHP), он показывает пакеты azbsd
галочками: каждый — готовый из репозитория (кнопка **Options** показывает, с чем он
собран: его описание, для PHP — опции configure и `CFLAGS` сборки, его режим `pkg` или
`static`, пакеты, от которых он зависит) или, для статического PHP, собранный здесь с
вашими опциями: **Options** на `phpXY-static` «build here» открывает меню модулей этой
версии и их опций (ниже) и запоминает выбор. На каждую версию в списке — ядро `phpXY`,
его модуль Apache `apache24-phpXY` и пакеты его модулей (`phpXY-<модуль>`,
[как в портах](https://github.com/azsupport/ports#the-packages)), какие есть в репозитории,
и `phpXY-static`; ядро или `apache24-phpXY` и статический PHP одной версии вместе не
принимаются, как и `phpXY-openssl` вместе с `phpXY-openssl-legacy`, модуль вместе с его
вариантом с OpenSSL (`phpXY-<модуль>-openssl`), два из четырёх пакетов redis (`phpXY-redis`
без сжатия, `phpXY-redis-lz4`, `phpXY-redis-zstd`, `phpXY-redis-lz4-zstd`), `php56-gd`
вместе с `php56-gd-t1lib` и модули на mysqlnd (mysqlnd, mysqli,
pdo_mysql, mysql, swoole, openswoole) частью с `-openssl`, частью без. По OK готовые
ставятся через `pkg install -r azbsd` (`yt-dlp` — через `pkg install yt-dlp`: его пакеты
Python — из FreeBSD), пакет `phpXY-static` каждого PHP, который надо
собрать, собирается с его выбором и предлагается к установке; для PHP, отмеченного без
Options, сначала идёт меню его версии.

Список пакетов (отмечены ffmpeg, ImageMagick 7 и готовый php74) и Options на php74: с чем
он собран.

<p><img src="docs/images/menu-packages.png" alt="Пакеты azbsd" width="800"></p>
<p><img src="docs/images/menu-packages-options.png" alt="С чем собран готовый php74" width="800"></p>

Меню версии (`sh azbsd-ports.sh 8.4` или `sh azbsd-ports.sh` внутри дерева исходников) — это
`make config` портов для этого форка: диалоги (bsddialog на FreeBSD 14 и новее, dialog
на 13) с описаниями из портов. В отличие от портов, всё встраивается в один PHP.

| Экран | Пункты |
|---|---|
| Опции сборки | опции `lang/phpXY` и `www/mod_phpXY`: SAPI, ZTS, отладка, IPv6, JIT OPcache, системная PCRE |
| Расширения | расширения `phpXY-extensions` плюс расширения PECL azsupport/ports (выбранные качает `tools/pecl.sh`; тогда нужен autoconf) |
| Опции отдельных расширений | какой libcurl, legacy-провайдер OpenSSL, драйверы PDO, обработчики DBA, сессии, сериализаторы и сжатие redis и memcached, Argon2 из libargon2 или из OpenSSL 3.2 в 8.4, … (у GD их нет: во всех версиях он берёт libgd пакета libgd с её форматами, с azbsd — её статическую; текст FreeType всегда) |

Расширение со своим экраном (curl, PDO, redis, …) отмечено в списке стрелкой
`--->`. Его экран идёт после списка, если расширение включено, а кнопка **Options**
списка открывает экран пункта под курсором сразу и потом возвращает список с курсором
на этом пункте (Cancel там всё отменяет); экран, показанный так, сразу после списка
второй раз не показывается. Выпадающих списков в диалогах нет, поэтому выбор одного
пункта открывается так.

Что от чего зависит, проверяется прямо при выборе — по скриптам configure и исходникам
C каждой ветки:

| Правило | Например |
|---|---|
| Расширение, которое нужно другому, включается с пояснением | XSL включает DOM, сериализатор igbinary у redis включает igbinary |
| То, что не может быть вместе, не пропускается | модуль Apache и embed-библиотека, imagick и gmagick, swoole и openswoole, ZTS и Argon2 из OpenSSL |

**BUILD** в главном меню собирает PHP с выбранным, делает из него пакет `phpXY-static` и
предлагает его поставить (`pkg add`). Ему нужны пакеты azbsd, с которыми линкуется
выбранное (`azbsd`, в нём и curl для PHP; `imagemagick7` для imagick), — их он ставит
сначала; вне дерева исходников он скачивает тарбол версии. Вручную, внутри дерева
исходников после `config-check.sh`, собирайте скриптом, который пишет меню, вместо
`config.installed.sh`:

```sh
sh azbsd-ports.sh
sh config.menu.sh
```

| Что | Как |
|---|---|
| Начинает с | того, что есть в установленной сборке (`config.installed.sh` от `config-check.sh`), сохраняя её окружение и прочие опции (layout, пути php.ini, `--build`). Без `config.installed.sh` — с нашей базовой сборки (`--disable-all`, CLI и OPcache; redis с igbinary и zstd, memcached на libmemcached без SASL: `--enable-redis --enable-igbinary --enable-redis-igbinary --enable-redis-zstd`, zstd в 7.4 и новее, `--enable-memcached --with-libmemcached-dir=/usr/local --disable-memcached-sasl`; SAPI и остальные расширения выбираются) с флагами компилятора, общими для всех сборок |
| Пишет | `config.menu.sh` — скрипт того же вида, с SAPI, опциями сборки и расширениями, выбранными в меню |
| Включено по умолчанию | OPcache внутри PHP и запрет загрузки расширений (опции этого форка, [ниже](#встроенный-opcache-и-запрет-загрузки-расширений)); встроенный curl там, где в базовой системе OpenSSL 3 (FreeBSD 14 и новее); Argon2 из OpenSSL — где 3.2 (FreeBSD 15) |
| Выключено, пока не выбрать | phpdbg: в 7.4 и новее меню пишет `--disable-phpdbg`, потому что `--disable-all` не трогает SAPI |
| Вводится на последнем экране | каталог установки (по умолчанию `/usr/local`, как у портов): PHP ставится туда в раскладке пакетов (ниже: `--prefix`, `--program-suffix=84`, `--sysconfdir=<каталог>/etc/php84`, `--libdir`, `--includedir` и `--datadir` с `php84`, `--mandir=<каталог>/share/man`); сборка из `/usr/local/phpXY` переезжает в `/usr/local` вместе с прочими путями внутри её старого каталога. С mysqli или pdo_mysql (5.6: с расширением mysql) — сокет MySQL (`/tmp/mysql.sock`): один `--with-mysql-sock` задаёт значение по умолчанию и `mysqli.default_socket`, и `pdo_mysql.default_socket` |
| Библиотеки | при установленном `azbsd` — статические библиотеки его статического дерева `/usr/local/azbsd/static` (через `config-check.sh` с `PHPDEPS=/usr/local/azbsd/static`; imagick — через `static/bin/MagickWand-config` из `ImageMagick7`, с 14.12.2026 — `libimagemagick7`), так что `php`, `php-fpm` и `libphp84.so` не требуют ничего из `/usr/local/lib` |
| Не пишется | `--infodir` (PHP не ставит info-страниц); `--localstatedir=/var` — только вместе с FPM (его читает один php-fpm) |
| Выбор | сохраняется так же, как его сохраняют порты, — в `/var/db/azbsd-ports/phpXY.options` (если своего нет, читается выбор `azsupport-ports.sh`, как скрипт назывался до 13.12.2026, из `/var/db/azsupport-ports`, иначе выбор `php-menu.sh`, как он назывался до 04.11.2026, из `/var/db/php-menu`) — и становится началом следующего запуска (`--reset` начинает заново) |
| В конце | пакеты, которые нужны выбору |
| Без диалогов | `sh azbsd-ports.sh --batch +GD -CGI` пишет скрипт; пункт со своего экрана включает и своё расширение (`+PDO_MYSQL` — PDO); `--batch --build` ещё и собирает пакет, `--batch --build --install` и ставит его |
| `--repo` | `sh azbsd-ports.sh --repo` пишет `/usr/local/etc/pkg/repos/azbsd.conf` под версию FreeBSD сервера (переменными pkg, `azbsd${VERSION_MAJOR}.${VERSION_MINOR}-amd64v<N>`) и уровень x86-64 процессора (с открытым ключом `freebsd/azbsd.pub`, если он есть, в `/usr/local/etc/pkg/keys/azbsd.pub`: подпись каталога проверяется), `PKG_RWHICH_DATABASE = NO` в `/usr/local/etc/pkg.conf`, если такой строки там нет, и обновляет каталог azbsd; репозиторий azsupport до 13.12.2026 он выключает (`enabled: no` в `azsupport.conf`); пока релиза этой FreeBSD и уровня нет, ничего не пишет |
| `--list` | `sh azbsd-ports.sh --list` показывает пункты, пути, их состояние и шаблоны |

**Шаблоны.** Сначала меню спрашивает, с чего начать: с того, что оно нашло (сохранённый
выбор, установленная сборка или значения по умолчанию), или с шаблона — набора выборов
под одно приложение; в главном меню это есть ещё раз («Templates»). Шаблон включает свои
пункты и выключает остальные SAPI и расширения, которые в нём названы; прочее остаётся
по умолчанию, то, что нужно его пунктам, включается тоже, а на экранах после этого можно
поменять что угодно. Без диалогов: `sh azbsd-ports.sh --batch --template=roundcube`.

**Пакет `phpXY-static`** (origin `azbsd/php84-static`; на версию — он или `phpXY` из репозитория azbsd), для 8.4:

| Файлы | Что это |
|---|---|
| `bin/php84`, `bin/php-cgi84`, `bin/phpize84`, `bin/php-config84`, `sbin/php-fpm84` | программы, с версией в конце имени (`--program-suffix`) |
| `etc/php84/php.ini` | php.ini, который читает PHP (`php.ini-production`; оба `php.ini-*` лежат рядом) |
| `etc/php84/php-fpm.conf`, `etc/php84/php-fpm.d/www.conf` | FPM: pid-файл `/var/run/php-fpm84.pid`, лог `/var/log/php-fpm84.log`, пул `www` на `/var/run/php-fpm84.sock` (пользователь и группа `www`, права 0660) |
| `etc/rc.d/php_fpm84` | rc.d-скрипт порта под эту версию: `sysrc php_fpm84_enable=YES`, `service php_fpm84 start`; php-fpm нескольких версий работают одновременно |
| `libexec/apache24/libphp84.so`, `etc/apache24/modules.d/280_mod_php84.conf.sample` | модуль Apache и образец его строк (`LoadModule`, обработчик `.php`, `DirectoryIndex`): инстанс Apache грузит модуль одной версии |
| `lib/php84`, `include/php84`, `share/php84` | остальное от PHP (их берут `phpize84` и `php-config84`) |

Файлы из `etc` сохраняются, если их поменяли (`@config`). Пакет зависит от пакетов azbsd,
с которыми слинкован (`azbsd`, `imagemagick7`), а в его аннотациях — опции
configure, `CFLAGS` и режим `static` (`pkg info -A php84-static`).

| Шаблон | PHP | Для чего |
|---|---|---|
| `roundcube` | 7.4 и новее | php-fpm и CLI (скрипты из `bin/`, cron) для [Roundcube](https://roundcube.net/) 1.6 (PHP 7.3+) и 1.7 (PHP 8.1+); сверено с Roundcube 1.6.20 и 1.7.5 |

Что шаблон `roundcube` включает и чего в нём нет:

| Группа | Расширения |
|---|---|
| Требует его инсталлятор | ctype, dom, filter, intl, json, mbstring с функциями регэкспов, openssl, session, PDO, xml |
| Его [страница wiki](https://github.com/roundcube/roundcubemail/wiki/Install-Requirements) и его библиотеки | fileinfo, iconv, sockets |
| Необязательные, кроме LDAP | curl (встроенный, для Guzzle), exif (ориентация фото JPEG), gd (JPEG, WebP и FreeType для 1.7), imagick, xmlwriter, zip |
| База данных | только MySQL и только через PDO (pdo_mysql) |
| Нет в нём | mysqli, PostgreSQL, SQLite, LDAP; pspell и enchant — их использует только проверка орфографии (`spellcheck_engine`), а она с Roundcube 1.5.0 по умолчанию выключена (`enable_spellcheck`) |

Меню с шаблоном `roundcube` (bsddialog в консоли FreeBSD 80x25, шрифт Terminus): с чего
начать, опции сборки, расширения, драйверы PDO через кнопку Options, опции curl, GD,
mbstring и OpenSSL, главное меню и скрипт, который оно пишет:

<p><img src="docs/images/menu-roundcube.gif" alt="azbsd-ports.sh с шаблоном roundcube" width="800"></p>

Кнопка Options на PDO и экран, который она открывает:

<p><img src="docs/images/menu-roundcube-options.png" alt="Кнопка Options на PDO" width="800"></p>
<p><img src="docs/images/menu-roundcube-pdo.png" alt="Драйверы PDO" width="800"></p>

Расширения с шаблоном `roundcube` и у базовой сборки (по умолчанию: CLI и OPcache, redis с igbinary и zstd, memcached без SASL):

<p><img src="docs/images/menu-roundcube-ext.png" alt="Расширения с шаблоном roundcube" width="800"></p>
<p><img src="docs/images/menu-bare-ext.png" alt="Расширения базовой сборки" width="800"></p>

<details>
<summary>Ещё экраны: с чего начать, опции сборки, главное меню, скрипты</summary>

<p><img src="docs/images/menu-start-roundcube.png" alt="С чего начать: по умолчанию или шаблон" width="800"></p>
<p><img src="docs/images/menu-roundcube-core.png" alt="Опции сборки с шаблоном roundcube" width="800"></p>
<p><img src="docs/images/menu-roundcube-ext2.png" alt="Ещё расширения с шаблоном roundcube" width="800"></p>
<p><img src="docs/images/menu-main.png" alt="Главное меню" width="800"></p>
<p><img src="docs/images/menu-roundcube-script.png" alt="Скрипт шаблона roundcube" width="800"></p>
<p><img src="docs/images/menu-bare-core.png" alt="Опции базовой сборки" width="800"></p>
<p><img src="docs/images/menu-bare-memcached.png" alt="Опции memcached" width="800"></p>
<p><img src="docs/images/menu-bare-redis.png" alt="Опции redis" width="800"></p>
<p><img src="docs/images/menu-bare-script.png" alt="Скрипт базовой сборки" width="800"></p>
<p><img src="docs/images/menu-bare.gif" alt="azbsd-ports.sh по умолчанию" width="800"></p>

</details>

Картинки делает [`tools/menu-screenshots.py`](tools/menu-screenshots.py) (pyte и
Pillow): bsddialog в терминале 80x25, шрифт Terminus и 16 цветов консоли FreeBSD.

### Встроенный OPcache и запрет загрузки расширений

Две опции configure этого форка, во всех ветках (патчи
`freebsd/patches/<версия>/feature-*.patch`). Обе выключены, пока их не задать;
`azbsd-ports.sh` включает обе по умолчанию — в том числе когда начинает с
`config.installed.sh` сборки, сделанной до них.

| Что | `--enable-opcache-static` | `--disable-extension-loading` |
|---|---|---|
| Действие | OPcache встраивается в PHP (одинаково в CLI, php-fpm, php-cgi и модуль Apache), как в PHP 8.5: `opcache.so` нет, строка `zend_extension` не нужна | PHP не загружает расширения во время работы; `php -i` показывает `Dynamic Library Support => disabled (--disable-extension-loading)` |
| Старые строки php.ini | оставшаяся `zend_extension=opcache.so` молча пропускается, даже если старый `opcache.so` ещё лежит в `extension_dir`; `opcache.enable` и прочие настройки `opcache.*` работают как раньше | строки `extension=` и `zend_extension=`, `dl()` и `php -z` отклоняются с предупреждением при старте, где назван файл; строка расширения, которое уже встроено (`extension=mysqli`), молча пропускается |
| configure останавливается | в 8.x вместе с ZTS и JIT (до PHP 8.5 JIT достаёт данные потока способом, который работает только из `opcache.so`): добавьте `--disable-opcache-jit` или соберите `opcache.so` | если какое-то расширение собиралось бы как `.so` (для OPcache добавьте `--enable-opcache-static`) |

Без меню добавьте их к сборке: `sh config.installed.sh --enable-opcache-static
--disable-extension-loading`. Когда такая сборка установлена, строки `extension=` и
`zend_extension=opcache.so` в php.ini больше не нужны.

### Кто собрал PHP

`PHP_BUILD_PROVIDER` в окружении configure называет, кто собрал PHP: `php -i`
показывает его в строке `Build Provider` (PHP 8.4 и новее — и в баннере `php -v`).
PHP 8.1 и новее читают переменную сами; форк добавляет её в 5.6 и 7.4
(`feature-3-build-provider.patch`), а во всех ветках каждый адрес `https://` в ней — ссылка в
HTML `phpinfo()` (`feature-3-build-provider-link.patch` с 8.1). Без переменной ничего не
меняется. Пакеты [azsupport/ports](https://github.com/azsupport/ports) задают
`aZBSD.com (https://azbsd.com), aZsupport.com (https://azsupport.com)`.

### Расширения PECL

В тарболах нет расширений PECL в `ext/` (с 07.12.2026): каждое расширение PECL каждой версии
PHP — отдельный порт в [azsupport/ports](https://github.com/azsupport/ports),
`<категория>/phpXY-<имя>` (`databases/php84-redis`, `graphics/php84-imagick7`, …), из
архива своего выпуска на GitHub. Его `Makefile.pecl` называет версию и архив
(`GH_ACCOUNT`, `GH_PROJECT`, `GH_TAGNAME`), `distinfo` — SHA-256 и размер архива,
`files/patch-*` — заплатки. Новый выпуск одного меняет только его порт: пересобираются его
пакеты, а не PHP и не остальные модули, и тарболы форка не меняются.

Сборка PHP со встроенными расширениями PECL берёт их из тех же портов через
[`tools/pecl.sh`](tools/pecl.sh). По их опциям configure (ниже) он качает каждый архив,
сверяет SHA-256 и размер, распаковывает в `ext/<имя>` с заплатками порта и запускает
`./buildconf --force` — для этого нужен autoconf (`pkg install autoconf`, 2.73; PHP 5.6
собирается с ним благодаря [`compat-autoconf-272.patch`](freebsd/patches/5.6/compat-autoconf-272.patch)); после
`./configure` проверяет, что каждое встроено. Молча ничего не теряется: расширение, которого
в портах нет для этого PHP, архив, который не скачался или с другой суммой, заплатка, которая
не легла, расширение, которое `./configure` не включил, — каждое останавливает сборку с
причиной; и `./configure` тарбола, собранный без них, останавливается на опции расширения
PECL (не запущен `sh pecl.sh prepare`), где раньше только предупредил бы о незнакомой опции и
собрал PHP без него. `config.installed.sh` из `config-check.sh` и сборки `azbsd-ports.sh` запускают
его сами (`pecl.sh` рядом со скриптом); вручную: `sh pecl.sh prepare <опции>`,
`./configure <опции>`, `sh pecl.sh check <опции>`. Без опций PECL ничего не меняется:
хватает `cc` и `make`. `sh pecl.sh list` показывает, что есть в портах для PHP дерева.

| Расширение | PHP 8.6 | PHP 8.5 | PHP 8.2, 8.3, 8.4 | PHP 8.1 | PHP 7.4 | PHP 5.6 |
|---|---|---|---|---|---|---|
| redis | 6.3.0 | 6.3.0 | 6.3.0 | 6.3.0 | 6.3.0 | 4.3.0 |
| memcached | 3.4.0 | 3.4.0 | 3.4.0 | 3.4.0 | 3.4.0 | 2.2.0 |
| memcache | 8.6 | 8.6 | 8.6 | 8.6 | 4.0.5.3 | 3.0.8 |
| igbinary | 3.2.16 | 3.2.16 | 3.2.16 | 3.2.16 | 3.2.16 | 2.0.8 |
| imagick | 3.8.1 | 3.8.1 | 3.8.1 | 3.8.1 | 3.8.1 | 3.8.1 |
| gmagick | 2.0.6RC1 | 2.0.6RC1 | 2.0.6RC1 | 2.0.6RC1 | 2.0.6RC1 | 1.1.7RC3 |
| swoole | — | 6.3.1 | 6.3.1 | 6.1.14 | 4.8.13 | — |
| OpenSwoole | — | 4.12.1 | 4.12.1 | 4.12.1 | 4.12.1 | — |
| excimer | 1.2.8 | 1.2.8 | 1.2.8 | 1.2.8 | 1.2.8 | — |
| mcrypt | 1.0.9 | 1.0.9 | 1.0.9 | 1.0.9 | 1.0.9 | в самом PHP 5.6 |
| ssh2 | 1.6.0 | 1.6.0 | 1.6.0 | 1.6.0 | 1.4.1 | 0.13 |
| gearman | 2.2.1 | 2.2.1 | 2.2.1 | 2.2.1 | 2.2.1 | 1.1.2 |

В PHP 8.5 — все расширения 8.4. Ни один выпуск gmagick и OpenSwoole 4.12 не поддерживает 8.5, поэтому они перенесены здесь: gmagick — с [`patch-gmagick-2.0.6RC1-8.5`](https://github.com/azsupport/ports/blob/main/graphics/php85-gmagick/files/patch-gmagick-2.0.6RC1-8.5) (PHP 8.5 убрал `zend_exception_get_default()`, которую вызывают все выпуски gmagick и его git master, последняя правка 10.10.2021), OpenSwoole 4.12.1 — с [`patch-openswoole-4.12.1-8.5`](https://github.com/azsupport/ports/blob/main/devel/php85-openswoole/files/patch-openswoole-4.12.1-8.5) (перенос 8.3 и 8.4 плюс функции завершения OpenSwoole: запись функции завершения в 8.5 не содержит `zend_fcall_info`); igbinary 3.2.16 — с исправлением порта FreeBSD ([`patch-igbinary-3.2.16-8.5`](https://github.com/azsupport/ports/blob/main/converters/php85-igbinary/files/patch-igbinary-3.2.16-8.5): PHP 8.5 убрал `ext/standard/php_smart_string.h`; в апстриме исправление только в 3.2.17RC1).

В PHP 8.6 — расширения 8.5, кроме swoole и OpenSwoole: swoole 6.3.1, как и его git master, останавливается с «require PHP version 8.5 or earlier», а OpenSwoole 4.12.1 здесь на 8.6 пока не перенесён. Как выпущены, с 8.6 собираются только memcache 8.6, excimer 1.2.8 и ssh2 1.6.0; остальные берут заплатку только для 8.6 в своём порту `<категория>/php86-<имя>`: исправления под 8.6 из их git-репозиториев, пока ни в одном выпуске (redis: session.save_path как `zend_string` и определения псевдонимов, которые 8.6 убрал; memcached; imagick; igbinary; mcrypt: операция seek фильтров потоков 8.6; gearman), и наша для gmagick (заплатка 8.5 плюс `offsetof()` вместо `XtOffsetOf()`, который 8.6 убрал).

Как их включить:

| Расширение | Опция configure | Пакет FreeBSD |
|---|---|---|
| [redis](https://pecl.php.net/package/redis) | `--enable-redis` | |
| [memcached](https://pecl.php.net/package/memcached) | `--enable-memcached --with-libmemcached-dir=/usr/local --disable-memcached-sasl` | `libmemcached` |
| [memcache](https://pecl.php.net/package/memcache) | `--enable-memcache` | |
| [igbinary](https://pecl.php.net/package/igbinary) | `--enable-igbinary`; как сериализатор для redis и memcached ещё `--enable-redis-igbinary` и `--enable-memcached-igbinary` | |
| [imagick](https://pecl.php.net/package/imagick) | `--with-imagick=/usr/local`; не вместе с gmagick | `ImageMagick7` или `ImageMagick7-nox11` |
| [gmagick](https://pecl.php.net/package/gmagick) | `--with-gmagick=/usr/local`; не вместе с imagick | `GraphicsMagick` |
| [swoole](https://pecl.php.net/package/swoole) (7.4–8.5) | `--enable-swoole`; не вместе с OpenSwoole | `brotli` (по желанию, для сжатия brotli) |
| [OpenSwoole](https://pecl.php.net/package/openswoole) (7.4–8.5) | `--enable-openswoole`; не вместе со swoole | |
| [excimer](https://pecl.php.net/package/excimer) (7.4+) | `--enable-excimer` | |
| [mcrypt](https://pecl.php.net/package/mcrypt) (7.4+) | `--with-mcrypt=/usr/local` | `libmcrypt` |
| [ssh2](https://pecl.php.net/package/ssh2) | `--with-ssh2=/usr/local`: `ssh2_connect()`, SCP, `ssh2.sftp://` | `libssh2` |

Версии — новейшие стабильные релизы PECL для каждой версии PHP, с такими исключениями:

| Исключение | Почему |
|---|---|
| memcache 3.0.8 для 5.6 | релиз, который дистрибутивы ставили для PHP 5.5/5.6; его единственный стабильный релиз 5.x — 2.2.7 от 2012 года |
| gmagick 2.0.6RC1, и 1.1.7RC3 для 5.6 | у gmagick стабильного релиза нет вовсе: 2.0.6RC1 (бета, 2021) плюс два более поздних коммита его git master с исправлениями для PHP 8.1 |
| OpenSwoole везде 4.12.1 | линия 4.x, на которой работают серверы (ниже) |

Архивы — архивы GitHub тегов выпусков git-репозиториев апстрима (у gmagick, где тегов
нет, у gearman 1.1.2 и memcache 3.0.8 — коммит выпуска), тот же код, что форк встраивал в
`ext/` до 07.12.2026; исправления, с которыми они собираются clang 19 и внутри php-src, и
модулем, — `files/patch-*` их портов. Расширениям нужен `--enable-session` (обработчики
сессий); в 5.6 и 7.4 redis нужен ещё `--enable-json`, а в 5.6 — `--enable-hash`.

Две пары можно собрать только по одному из пары, и configure останавливается, если
заданы обе опции пары. Чтобы на сервере были оба из пары, встройте один в PHP, а другой
соберите отдельным модулем через `phpize`.

| Пара | Почему не в одном PHP |
|---|---|
| imagick и gmagick | gmagick линкуется с GraphicsMagick того GraphicsMagick-config, что найдёт (`--with-gmagick=/usr/local`: официального пакета, без префикса символов), а у него имена функций MagickWand — те же, что у ImageMagick, так что imagick и gmagick вызывали бы библиотеку друг друга. Пакеты `phpXY-gmagick` и `phpXY-imagick7` (или `phpXY-imagick6`) [azsupport/ports](https://github.com/azsupport/ports) грузятся в один PHP: их GraphicsMagick экспортирует все имена с префиксом Gm |
| swoole и OpenSwoole | OpenSwoole — форк swoole с теми же символами C++ |

OpenSwoole — 4.12.1 для всех версий с 7.4, линия 4.x, на которой работают серверы:
OpenSwoole 22 и новее изменили API (пространство имён `OpenSwoole\`, настройки ini
`openswoole.*`, нет `Co\` и `swoole.use_shortname`). 4.12 в апстриме поддерживает PHP
до 8.2; для 8.3 и 8.4 патч портирует её:

| PHP | Изменение |
|---|---|
| 8.3+ | новый `php_url_encode_hash_ex()` из 8.3 |
| 8.3+ | границы стека C, которые проверяет PHP 8.3, следуют за стеками корутин (иначе каждый вызов в корутине падает с «Maximum call stack size reached») |
| 8.4 | `zend_str_tolower()` вместо `php_strtolower()` (её нет в 8.4) |
| 8.4 | `exit()` в корутине или сервере по-прежнему бросает `Swoole\ExitException` (в 8.4 exit стал функцией) |
| 8.4 | встроенная библиотека PHP явно объявляет свои nullable-параметры (уведомления об устаревании в PHP 8.4) |
| 8.5 | функции завершения OpenSwoole регистрируются с `zend_fcall_info_cache`, который заполняет `zend_is_callable_ex()`, как это делает `register_shutdown_function()` (запись функции завершения в 8.5 не содержит `zend_fcall_info`): [`patch-openswoole-4.12.1-8.5`](https://github.com/azsupport/ports/blob/main/devel/php85-openswoole/files/patch-openswoole-4.12.1-8.5) |

Что ещё меняют патчи:

| Расширение | В апстриме | С патчем |
|---|---|---|
| swoole, OpenSwoole | включены по умолчанию (`--enable-swoole`, `--enable-openswoole`), а configure OpenSwoole проверяет переменную swoole вместо своей: внутри php-src это встроило бы их в каждый PHP (без `--disable-all`, а OpenSwoole даже с ним) | выключены по умолчанию |
| swoole 4.8 и 6.1, OpenSwoole | свой `--enable-openssl`: внутри php-src он сбрасывал настройку `--with-openssl`, и mysqlnd тогда собирался без своего кода OpenSSL (RSA для `caching_sha2_password`) | убран: они берут OpenSSL, если PHP собран `--with-openssl` |
| swoole, OpenSwoole | дописывают `-std=c++11`/`-std=c++14` в `CXXFLAGS`, а внутри php-src это действовало бы и на ext/intl (ICU 75 и новее нужен C++17) | убрано |
| OpenSwoole | порта FreeBSD нет, и на FreeBSD он не компилировался: его `swoole_socket.h` подключает `<netinet/ip6.h>` раньше `<sys/types.h>`, а его hiredis задаёт `_XOPEN_SOURCE`, который прячет типы BSD, нужные `<netinet/ip6.h>` | исправлено и то и другое; тестовая сборка собирает его вместе с gmagick на 7.4–8.5 |
| excimer | в FreeBSD нет `gettid()`, поэтому excimer 1.2.4 и новее там не компилировался (порт `devel/pecl-excimer` остался на 1.2.3) | id потока своего таймера берёт из `pthread_getthreadid_np()`; `-fvisibility=hidden` только своим исходникам |

igbinary как сериализатор (`--enable-memcached-igbinary`, `--enable-redis-igbinary`):

| Расширение | С igbinary как сериализатором |
|---|---|
| memcached | igbinary становится сериализатором по умолчанию (`memcached.serializer = igbinary`) для массивов и объектов. PHP без igbinary такие значения прочитать не сможет, поэтому, пока серверы с ним и без него делят один memcached, задайте в `php.ini` `memcached.serializer = php`. Значения, уже сохранённые сериализатором php, читаются в любом случае |
| redis | ничего не сериализует, пока не задан `Redis::OPT_SERIALIZER`, так что там igbinary используется только там, где код просит `Redis::SERIALIZER_IGBINARY` |

Как добавить их к пересборке:

| Способ | Что делать |
|---|---|
| Вручную | допишите опции после `sh config.installed.sh`, например `sh config.installed.sh --enable-redis --enable-memcache` (он запустит `pecl.sh`: нужен autoconf), и уберите из `php.ini` строки `extension=redis.so` старых отдельных модулей |
| Скрипт | `config-check.sh` сам не добавляет их в `config.installed.sh`: для отдельных модулей установленного PHP, которые есть в портах для его версии, он в конце печатает готовую к копированию полную команду — `sh config.installed.sh` с их опциями. Опции несут то, с чем модули были собраны (`php --ri`: сериализатор igbinary, lzf/zstd/lz4, SASL, curl у swoole, c-ares, pgsql), плюс `--enable-json`, `--enable-hash` или `--enable-session`, если в установленной сборке нет того, что им нужно; отчёт перечисляет строки `extension=` (файл и строку), которые надо убрать после `make install` |
| Пакеты | `config-check.sh --pkg` превращает установленные пакеты портов расширений PECL в опции, как и прочие пакеты расширений |

Новые релизы этих расширений находит ежедневная [проверка апстрима](#проверка-апстрима) — по `Makefile.pecl` их портов.

### OpenSSL

| PHP | С OpenSSL 3 базовой системы (FreeBSD 14 и 15; 3.5.6 во FreeBSD 15.1) |
|---|---|
| 8.1+ | поддерживается в апстриме: `--with-openssl` |
| 7.4 | [`compat-openssl3.patch`](freebsd/patches/7.4/compat-openssl3.patch): хватает `--with-openssl`, потому что FreeBSD поставляет `openssl.pc`. RC4 (по умолчанию у `openssl_seal()`), Blowfish, DES, RC2, CAST5 и MD4 требуют `--with-openssl-legacy-provider` (ниже) |
| 5.6 | [`compat-openssl3.patch`](freebsd/patches/5.6/compat-openssl3.patch) с `--with-openssl=/usr` и тем же `--with-openssl-legacy-provider`, что и 7.4. Сверх того `tls://` и `STREAM_CRYPTO_METHOD_TLS_*` договариваются о TLS 1.0–1.3: 5.6 ограничивает их TLS 1.0, который OpenSSL 3 на своём уровне безопасности по умолчанию отвергает, так что они не могли соединиться вовсе (`ssl://`, `https://` и `STREAM_CRYPTO_METHOD_SSLv23_*` и так выбирали новейшую версию) |

Что в 7.4 и 5.6 ведёт себя иначе, чем с OpenSSL 1.1, — это сам OpenSSL 3, так же как с
PHP 8.x; сборка 7.4 или 5.6 с отдельным OpenSSL 1.1 ведёт себя как раньше:

| Случай | С OpenSSL 3 |
|---|---|
| TLS 1.0 и 1.1 | по умолчанию выключены |
| Расшифровка RSA PKCS#1 v1.5 неверным ключом | возвращает случайные байты вместо ошибки (защита от атаки Marvin) |
| Ключи DSA/DH короче 512 бит, сертификаты с неправильно записанным временем | отклоняются |

Опция `--with-openssl-legacy-provider`:

| Что | Как |
|---|---|
| Действие | загружает legacy-провайдер OpenSSL 3 вместе с провайдером по умолчанию при старте, так что RC4, Blowfish, DES, RC2, CAST5, MD4 и подобные работают без правки `openssl.cnf` |
| Где есть | в апстриме PHP 8.4 ([php-src GH-13951](https://github.com/php/php-src/pull/13951)); этот форк добавляет ту же опцию в 5.6, 7.4, 8.1, 8.2 и 8.3. По умолчанию выключена, как в апстриме |
| Модуль | `/usr/lib/ossl-modules/legacy.so`, часть базовой системы FreeBSD 14 и 15; если его нет, PHP стартует, а эти алгоритмы остаются недоступны |
| OpenSSL 1.1 | в базовой системе FreeBSD 13.x: ничего не меняет — алгоритмы там встроены |
| Скрипт | `config-check.sh` добавляет её к сборке с OpenSSL 3, если установленный PHP умеет RC4 (собран с OpenSSL 1.1 или с legacy-провайдером), чтобы данные, зашифрованные на старой сборке `openssl_encrypt(..., "rc4", ...)`, оставались читаемыми, и всегда для 5.6 и 7.4, у которых `openssl_seal()` по умолчанию использует RC4. `sh config.installed.sh --without-openssl-legacy-provider` её убирает |

### Встроенный curl

Каждая ветка несёт curl в `ext/curl/libcurl` и нужные ему библиотеки в
`ext/curl/deps` — файлы релизов их портов FreeBSD, с SHA-256 из их distinfo; новый
релиз раньше порта — только если он закрывает уязвимость, которая нас касается, или
нашу ошибку. Порты отслеживаются ради патчей сборки и нужного для FreeBSD
([`freebsd/curl.conf`](freebsd/curl.conf),
[`freebsd/curl-deps.conf`](freebsd/curl-deps.conf); в дерево их кладёт
[`tools/curl-sources.sh`](tools/curl-sources.sh)):

| Библиотека | Версия | Порт FreeBSD | Для чего она curl |
|---|---|---|---|
| curl | 8.24.0 | `ftp/curl` | с патчем configure этого порта; 8.24.0 раньше порта (у него 8.23.0) закрывает девять уязвимостей libcurl, которые касаются этой сборки: CVE-2026-111480, 111481, 111482, 111878, 111950, 111952, 111954, 124333, 124334 |
| c-ares | 1.34.9 | `dns/c-ares` | резолвит имена (ниже) |
| nghttp2 | 1.71.0 | `www/libnghttp2` | HTTP/2 |
| brotli | 1.2.1 | `archivers/brotli` | ответы в `br` (`CURLOPT_ENCODING`); 1.2.1 исправляет CVE-2026-111497 — запись за границей в декодере |
| zstd | 1.6.0 | `archivers/zstd` | ответы в `zstd` (`CURLOPT_ENCODING`); 1.6.0 раньше порта закрывает CVE-2026-124851 — потоковый декодер отдавал неинициализированную память |
| libidn2 | 2.3.8 | `dns/libidn2` | международные доменные имена (IDN) |
| libpsl | 0.23.3 | `dns/libpsl` | список публичных суффиксов: никаких cookies на целый публичный суффикс вроде `co.uk` |
| список публичных суффиксов | при работе | `dns/public_suffix_list` | с 19.12.2026 не встроен (до того — список от 30.11.2026): libpsl при работе читает `/usr/local/share/public_suffix_list/public_suffix_list.dat` пакета `public_suffix_list`, и новому списку не нужен новый PHP; без этого файла curl не берёт ни одной cookie для домена, а `configure` об этом предупреждает |
| libssh2 | 1.11.1 | `security/libssh2` | SCP и SFTP (`scp://`, `sftp://`), с OpenSSL самого curl, патчами своего порта и исправлениями безопасности 2025 и 2026 годов после 1.11.1 ([`freebsd/curl/libssh2-1.11.1.patch`](freebsd/curl/libssh2-1.11.1.patch)); без старых алгоритмов SSH: MAC на MD5, 3DES, RC4, Blowfish, CAST (сервер, у которого есть только они, недоступен; MD5 отпечатка ключа хоста остаётся) |

Как он собирается и работает:

| Что | Как |
|---|---|
| Сборка | `--with-curl=bundled` собирает всё это во время `configure` (две-три минуты, лог в `ext/curl/libcurl-build.log`) одними cc и make и линкует в PHP статически, с тем OpenSSL, который берёт сам PHP |
| Пакеты | только `public_suffix_list` (список libpsl, выше): с `--with-curl=bundled` PHP не зависит ни от пакета curl, ни от его библиотек, а его curl так же свеж, как тарбол |
| Чего среди них нет | libunistring (libidn2 собирает ту её часть, которая ему нужна) и IDN-библиотеки для libpsl (curl отдаёт ей имена хостов уже в punycode, а правила списка в UTF-8 libpsl сама переводит в punycode) |
| Символы | символы curl не экспортируются из `php` и `libphp.so`, символы его библиотек локальны в `libcurl.a`, так что модуль, который грузит libcurl системы или несёт свою копию nghttp2 (swoole), с ними не смешивается |
| Системный libcurl | его по-прежнему берёт простой `--with-curl` |
| OpenSSL | curl 8.18.0 и новее нужен OpenSSL 3.0 или новее. Во FreeBSD 13.x в базовой системе OpenSSL 1.1.1, поэтому там `config-check.sh` оставляет `--with-curl` (пакет curl) и объясняет почему; на FreeBSD 14 и 15 он пишет `--with-curl=bundled` |
| Исправления безопасности | curl или одной из его библиотек попадают в PHP с пересборкой: ежедневная [проверка апстрима](#проверка-апстрима) открывает issue на каждый новый релиз (теги их репозиториев), на изменения их портов FreeBSD и когда порт взял файл релиза, которого нет в бандле (его distinfo). Релиз приходит вместе с портом; раньше — только ради уязвимости, которая нас касается, или нашей ошибки: issue о релизе называет CVE и GHSA из его заметок |
| Пакеты azbsd | `tools/azbsd-build.sh` из azsupport/ports (пакет `azbsd`) собирает curl и эти библиотеки из тех же файлов так же: статически в `/usr/local/azbsd/static` (с ними линкуется `phpXY-static`: `--with-curl=/usr/local/azbsd/static`) и разделяемыми в `/usr/local/azbsd/lib` (модуль curl PHP-пакетов). Пакет `curl` (`bin/curl`, `lib/libcurl.so.4` вместо тех, что из порта) — отдельная сборка того же релиза с опциями порта ([Пакеты](#пакеты-репозиторий-azbsd)) |

Опции — как в порту FreeBSD, с такими отличиями:

| Отличие | Почему |
|---|---|
| имена резолвит c-ares (опция порта `CARES`, а не `THREADED_RESOLVER`) | зависший запрос к DNS не держит воркер (ниже) |
| нет IMAP, POP3, SMTP | PHPMailer, Symfony Mailer, Roundcube и IMAP-библиотеки ходят к почтовым серверам своими сокетами |
| нет WebSocket (`ws://`, `wss://`) | в PHP нет `curl_ws_send()` и `curl_ws_recv()`; в master php-src их тоже нет, только `CURLOPT_WS_OPTIONS` |
| нет NTLM | слабый, в curl с 8.20 только по явному включению, в 8.24.0 удалён из curl; нужен лишь старым серверам и прокси Microsoft |
| нет headers API, экспорта TLS-сессий, `curl_easy_option_*`, текстового индикатора прогресса | PHP ничего из этого не вызывает; `CURLOPT_PROGRESSFUNCTION` и `CURLOPT_XFERINFOFUNCTION` работают |
| нет DICT, Gopher, IPFS, MQTT, RTSP, Telnet, TFTP, LDAP, GSSAPI | редкие протоколы |
| SCP и SFTP (libssh2) | в порте выключены; здесь включены для передачи файлов на другие серверы (aZ, 10.11.2026) |

c-ares здесь не ради скорости: время уходит на ответ DNS-сервера, а A и AAAA curl 8.23 и
так спрашивает параллельно. Разница — когда DNS-сервер не отвечает:

| Случай | Threaded-резолвер (`getaddrinfo()`) | c-ares |
|---|---|---|
| DNS-сервер не отвечает | `getaddrinfo()` прервать нельзя, поэтому хэндл ждёт на `curl_close()` (в 8.x — когда `$ch` уничтожается, самое позднее в конце запроса), пока тот не сдастся: с `resolv.conf` FreeBSD по умолчанию — не меньше 15 секунд на имя, а воркеры Apache и FPM тем временем копятся | бросает запрос сразу, и `CURLOPT_TIMEOUT` соблюдается. Проверено с DNS-сервером, который не отвечает, и `CURLOPT_TIMEOUT_MS` 1500: `curl_exec()` вернулся через 1,5 с, хэндл освободился сразу |
| `CURLOPT_DNS_SERVERS` и соседние опции | недоступны | работают |
| Что читает | резолвер системы, с модулями NSS | сам читает `/etc/resolv.conf`, `/etc/hosts` и строку `hosts:` из `/etc/nsswitch.conf`; модули NSS не используются |

Что встроенный curl оставляет:

| Оставлено | Что |
|---|---|
| Протоколы | HTTP(S), FTP(S), FILE (им могут пользоваться старые скрипты), SCP, SFTP |
| Возможности | HTTP/2, прокси, cookies, multipart (`CURLFile`), Unix-сокеты, IDN, PSL, brotli, zstd |
| Возможности, которые код должен включить сам | alt-svc, HSTS, DoH, AWS SigV4, `.netrc` |

### Встроенная PCRE

php-src несёт старую PCRE с известными ошибками безопасности памяти, а PHP использует JIT
по умолчанию (`pcre.jit=1`, с 7.0). Каждая ветка здесь несёт вместо неё новейший релиз
([`freebsd/pcre.conf`](freebsd/pcre.conf)):

| PHP | В php-src | Здесь |
|---|---|---|
| 8.6 | PCRE2 10.44 | PCRE2 10.49 |
| 8.5 | PCRE2 10.44 | PCRE2 10.49 |
| 8.4 | PCRE2 10.44 (и в master php-src тоже, октябрь 2026) | PCRE2 10.49 |
| 8.3 | PCRE2 10.42 | PCRE2 10.49 |
| 8.2 | PCRE2 10.40 | PCRE2 10.49 |
| 8.1 | PCRE2 10.39 | PCRE2 10.49 |
| 7.4 | PCRE2 10.35 | PCRE2 10.49 |
| 5.6 | PCRE 8.38, 2015 года | PCRE 8.45, последний релиз PCRE1 |

Ошибки старых копий:

| Ошибка | Исправлена в | Ветки |
|---|---|---|
| чтение за границей в JIT-компиляторе ([CVE-2022-1586](https://osv.dev/vulnerability/CVE-2022-1586), [CVE-2022-1587](https://osv.dev/vulnerability/CVE-2022-1587)) | PCRE2 10.40 | 7.4, 8.1 |
| чтение и запись за границей, в том числе в `pcre2_match` после отката JIT на неверном UTF ([CVE-2026-89156](https://security-tracker.debian.org/tracker/CVE-2026-89156); [oss-security, 04.09.2026](https://openwall.com/lists/oss-security/2026/09/04/7)) | PCRE2 10.48 | 7.4–8.6 |
| запись за границей в JIT с шаблоном под контролем атакующего ([CVE-2026-103111](https://app.opencve.io/cve/CVE-2026-103111)) | PCRE2 10.49 | 7.4–8.6 |
| ошибки JIT CVE-2017-6004 и CVE-2019-20838, переполнение целого CVE-2020-14155 и прочие исправления 8.39–8.45 (сама 5.6 JIT не использует) | PCRE 8.39–8.45 | 5.6 |

Как релиз попадает в дерево:

| Что | Как |
|---|---|
| Релиз | синк распаковывает тарбол релиза (его SHA-256 — тот же, что в `devel/pcre2` или `devel/pcre` freebsd-ports) |
| Импорт | [`freebsd/pcre/import-pcre2.sh`](freebsd/pcre/import-pcre2.sh) (5.6: [`import-pcre1.sh`](freebsd/pcre/import-pcre1.sh)) так же, как это делает php-src: исходники библиотеки, собственный `config.h` PHP (плюс умолчания релиза, которых в нём нет, например `MAX_VARLOOKBEHIND` для 7.4–8.3), список исходников в `ext/pcre/config0.m4` |
| Имена функций | PHP переименовывает функции своей встроенной PCRE в `main/php_compat.h` (`pcre2_compile_8` становится `php_pcre2_compile`), так что libpcre2, которую загрузил Apache, не перехватывает их вызовы. В списке php-src нет функций, добавленных после PCRE2 10.30 (и функций JIT у PCRE 8.x), а `pcre2_substitute` в 10.49 вызывает одну из них, поэтому импорт переименовывает и их |
| Тесты | тесты `ext/pcre` проходят как раньше; те, что печатают сообщения библиотеки, ожидают и старую, и новую формулировку, как в php-src с 8.1 и 8.3 (`freebsd/pcre/tests-<версия>.patch`) |
| Исправления | то, чего нет в выпуске и что несёт дистрибутив, — после импорта (`freebsd/pcre/pcre-<версия>.patch`, тот же, что патч порта в azsupport/ports): 10.49 — граница обратного прохода `pcre2_dfa_match()` и `\X` в JIT (GHSA-9qww-pwc4-77qq, патчи SUSE), 8.45 — инициализированная таблица имён скомпилированного шаблона (Fedora) |
| Новые возможности | новая PCRE приносит их и в старые ветки: PHP 7.4 с 10.49 понимает lookbehind ограниченной переменной длины, например `(?<=a{1,3})b` |
| Системная PCRE | её по-прежнему берёт `--with-external-pcre` (5.6: `--with-pcre-regex=DIR`). `config-check.sh` не пишет эти опции, если PCRE дерева не старее системной, так что сборке не нужен пакет `pcre2` или `pcre`, и говорит об этом; если в системе библиотека новее, опция остаётся |
| Новые релизы | ежедневная [проверка апстрима](#проверка-апстрима) открывает issue на каждый новый релиз PCRE2 |

## Пакеты: репозиторий azbsd

Репозиторий pkg azbsd для FreeBSD 15 (amd64) с 08.11.2026 собирает и публикует
[azsupport/ports](https://github.com/azsupport/ports): оверлей портов FreeBSD, по порту
на пакет, каждый изменён против официального порта только там, где это нужно; PHP —
из тарболов релизов этого форка. В его [README](https://github.com/azsupport/ports#readme)
— пакеты, раскладка PHP на сервере, как сервер читает репозиторий и как пакеты
собираются. До этого их собирал сам форк (workflow `azsupport.yml` и `azsupport-php.yml`).

| Пакет | Что в нём |
|---|---|
| `azbsd` | статические библиотеки сборок, `/usr/local/azbsd/static`, — для сборки PHP на сервере ([`azbsd-ports.sh`](#azbsd-portssh-пакеты-и-что-войдёт-в-php) и [`config-check.sh`](tools/config-check.sh), у которых `PHPDEPS` — `/usr/local/azbsd/static`); его OpenSSL — пакета `openssl` репозитория |
| `azbsd-<библиотека>` | разделяемые библиотеки сборок, по пакету на каждую (`azbsd-libxml2`, `azbsd-icu`, ...), в `/usr/local/azbsd` (run path `/usr/local/azbsd/lib`, без ldconfig) — для пакетов, которые с ними слинкованы |
| `curl`, `ffmpeg`, `imagemagick6`, `imagemagick7`, `imagemagick67`, `graphicsmagick`, `mc`, `yt-dlp` | программы, вместо пакетов портов: [FFmpeg](#ffmpeg-для-видеосайтов), [ImageMagick 6 и 7](#imagemagick-6-и-7-для-видеосайтов), [mc](https://github.com/azsupport/ports/blob/main/README.ru.md#пакеты) (Midnight Commander с SFTP, без X11 и переводов; zip, 7z, rar и ISO открывает через `tar` базы) |
| `phpXY`, `apache24-phpXY`, `phpXY-<модуль>` | PHP этого форка так, как он в портах: ядро (CLI, php-fpm, phpize), модуль Apache и по пакету на модуль (`php74-gd`, `php74-redis`, …), версии рядом |

На сервере от root `azbsd-ports.sh --repo` записывает репозиторий под версию FreeBSD сервера
и уровень его процессора и обновляет его каталог: x86-64-v3 (на FreeBSD 15.1 — релиз
`azbsd15.1-amd64v3` из azsupport/ports), если `cc -march=native` знает у процессора AVX2,
BMI2, FMA, F16C, LZCNT и MOVBE, иначе x86-64-v2 (`azbsd15.1-amd64v2`); x86-64-v4
(`azbsd15.1-amd64v4`) — если ещё и AVX512F, AVX512BW, AVX512CD, AVX512DQ и AVX512VL и
этот релиз есть (собирается только по запросу и пока не опубликован, так что до тех пор
x86-64-v3), с открытым ключом. Его url называет FreeBSD переменными pkg,
`azbsd${VERSION_MAJOR}.${VERSION_MINOR}-amd64v3`, — строка README azsupport/ports: pkg
подставляет в них версию сервера, и после обновления FreeBSD читает релиз новой версии.
Вместе с ним в `/usr/local/etc/pkg.conf` идёт `PKG_RWHICH_DATABASE = NO` (если такой строки
там нет): pkg 2.9 тогда не качает при каждом обновлении каталога список файлов всех его
пакетов, который читает только `pkg rwhich`. Он пишет релиз, какой уровень взял и почему, и
SHA-256 ключа. Пока релиза версии FreeBSD сервера и его уровня нет, он ничего не пишет и
говорит об этом.
Дальше пакеты ставятся через `pkg install -r azbsd` или через меню `sh azbsd-ports.sh`:

```sh
fetch https://github.com/azsupport/php-src/releases/download/azbsd-ports/azbsd-ports.sh
sh azbsd-ports.sh --repo
pkg install -r azbsd curl ffmpeg imagemagick67
pkg install -r azbsd php84 apache24-php84 php84-opcache php84-gd php84-mbstring php84-openssl-legacy
```

То же вручную и строки установки каждой версии PHP — в
[README azsupport/ports](https://github.com/azsupport/ports/blob/main/README.ru.md#сервер-и-репозиторий-azbsd).

До 13.12.2026 репозиторий назывался azsupport: `azsupport.conf` с ключом `azsupport.pub`
(тот же ключ), пакет `azsupport` в `/usr/local/azsupport`, релизы `azsupport-fbsd15-amd64v3`
и `-v2` (до 07.12.2026 — `azsupport-fbsd15-amd64-v3` и `-v2`), а скрипт — `azsupport-ports.sh`,
файл релиза `azsupport-ports`; релизы этих имён остаются как были и больше не публикуются.
На сервере azsupport меню и сборка PHP переводят репозиторий на azbsd, когда релиз его
версии FreeBSD и уровня есть: `azbsd.conf` с url `azbsd${VERSION_MAJOR}.${VERSION_MINOR}-amd64v<N>`
и ключом `azbsd.pub`, `PKG_RWHICH_DATABASE = NO` в `pkg.conf`, `enabled: no` в
`azsupport.conf` (обратно — `enabled: yes` там, `rm /usr/local/etc/pkg/repos/azbsd.conf`,
`pkg update -f -r azsupport`) и `pkg update -f -r azbsd`; `--repo` пишет `azbsd.conf` и так же
выключает `azsupport.conf`. url снимка (`<релиз>-<ГГММДДЧЧММ>`, `<релиз>-<ГГГГММДД>-<ЧЧММ>`)
они оставляют как есть. Пакеты azsupport затем переходят через `pkg upgrade -r azbsd`, а
`pkg delete azsupport` убирает `/usr/local/azsupport`
([README azsupport/ports](https://github.com/azsupport/ports/blob/main/README.ru.md#сервер-репозитория-azsupport)).
Выбор, сохранённый `azsupport-ports.sh` (`/var/db/azsupport-ports`), читается, если в
`/var/db/azbsd-ports` своего нет.

С 13.12.2026 по 14.12.2026 релизы назывались `azbsd-15-amd64v3` и `azbsd-15-amd64v2`, без
минорной версии FreeBSD; они остаются как были и больше не публикуются. Сервер, чей
`azbsd.conf` называет их, получает нынешний url от `--repo` или sed из
[README azsupport/ports](https://github.com/azsupport/ports/blob/main/README.ru.md#сервер-с-именами-до-14122026).

Каталог подписан ключом aZ. `azbsd-ports.sh --repo` берёт его открытый ключ
[`freebsd/azbsd.pub`](freebsd/azbsd.pub) (тот же ключ, что `keys/azbsd.pub` в azsupport/ports;
рядом со скриптом, из клона форка, откуда он запущен, иначе — с `master`), кладёт его в
`/usr/local/etc/pkg/keys/azbsd.pub` и пишет `signature_type: "pubkey"`: `pkg update -r azbsd`
тогда не примет каталог, подпись которого не сходится. `sha256
/usr/local/etc/pkg/keys/azbsd.pub` даёт SHA-256, названный в README azsupport/ports.
[`freebsd/azsupport.pub`](freebsd/azsupport.pub) — тот же файл под именем до 13.12.2026, для копий
`azsupport-ports.sh` на серверах.

| Настройка или случай | Что делает |
|---|---|
| `priority: 100` | для пакета, который есть в обоих, pkg предпочитает azbsd репозиторию FreeBSD (приоритет 0) |
| С пакетов портов | `pkg install -r azbsd <пакет>` ставит пакет azbsd на место пакета порта. В `ffmpeg`, `imagemagick6`, `imagemagick7` и `imagemagick67` из azbsd нет разделяемых библиотек портов (`libavcodec.so`, `libMagickWand-7.so` в `/usr/local/lib`, …): если они нужны другому пакету (`pkg info -r ffmpeg`), оставьте пакет порта |
| Статический PHP | `phpXY-static` (origin `azbsd/phpXY-static`), всё вшито в один PHP и слинковано со статическими библиотеками `azbsd`, собирает на сервере `azbsd-ports.sh` с опциями, выбранными в его меню ([его файлы](#azbsd-portssh-пакеты-и-что-войдёт-в-php)); на версию pkg ставит либо его, либо `phpXY` из репозитория — файлы у них те же. Готовых `phpXY-static` в репозитории нет |
| С `/usr/local/phpXY` | `sh azbsd-ports.sh` начинает с опций PHP, установленного там, и собирает пакет `phpXY-static` в `/usr/local`: php.ini тогда — `/usr/local/etc/phpXY/php.ini`, php-fpm — `service php_fpmXY`, а модуль Apache остаётся файлом `libexec/apache24/libphpXY.so`. Старый каталог остаётся, пока его не удалить |

## FFmpeg для видеосайтов

Пакет `ffmpeg` из [репозитория azbsd](#пакеты-репозиторий-azbsd) вместо пакета порта:
`ffmpeg` и `ffprobe` для видеосайтов на FreeBSD 15, только с тем, что сайтам
нужно: [`multimedia/ffmpeg/files/ffmpeg.conf`](https://github.com/azsupport/ports/blob/main/multimedia/ffmpeg/files/ffmpeg.conf) в azsupport/ports. FFmpeg определяет формат файла по
содержимому, а не по имени, поэтому любой собранный демультиплексор доступен
загруженному файлу: плейлист с именем `video.mp4` попадёт в демультиплексор HLS, а тот
читает перечисленные в нём файлы и адреса. В этой сборке нет сети и плейлистов;
остальные демультиплексоры и декодеры FFmpeg не собраны.

| Что | Форматы |
|---|---|
| Читает (по содержимому) | mov (mp4, m4v, mov), matroska (mkv, webm), MPEG-TS (HLS-загрузка yt-dlp — это MPEG-TS в `.mp4`: yt-dlp граберов переупаковывает её в MP4), картинки JPEG, PNG и WebP |
| Читает, только когда попросят | image2 по имени файла (`task-%d.jpg`), concat с `-f concat` (не по содержимому: [`concat-no-probe.patch`](https://github.com/azsupport/ports/blob/main/multimedia/ffmpeg/files/ffmpeg/concat-no-probe.patch)), устройство lavfi с `-f lavfi` (`anullsrc`) |
| Декодеры | H.264, HEVC, AV1 (dav1d), VP9, VP8, MJPEG; AAC, MP3, Opus, Vorbis, AC3, E-AC3, PCM; JPEG, PNG, WebP. Декодеров и кодировщиков субтитров нет: конвертация и склейка с `-c copy` субтитры не переносят (сам ffmpeg берёт их, только если для них есть кодировщик) и из-за них не падают |
| Фильтры битового потока | h264_mp4toannexb (склейки через concat); vp9_superframe, aac_adtstoasc и pgs_frame_merge приходят с мультиплексорами mov, mp4 и matroska, которые сами ставят их, где нужно (кадры VP9, ещё не собранные в суперкадры; AAC с заголовками ADTS из MPEG-TS) |
| Пишет | H.264 (libx264) только в 8 бит 4:2:0 — то, что играют браузеры ([`libx264-8bit-420.patch`](https://github.com/azsupport/ports/blob/main/multimedia/ffmpeg/files/ffmpeg/libx264-8bit-420.patch)): загрузку в 10 бит (HEVC с телефона), 4:2:2 (MJPEG с фотоаппарата) или 4:4:4 он переводит в него без `-pix_fmt yuv420p` в команде — иначе вышли бы H.264 High 10, High 4:2:2 или High 4:4:4, которые Safari и айфоны не играют; AAC; скриншоты JPEG, PNG и WebP (libwebp); mp4, mov, matroska, image2, mjpeg, null |
| Фильтры | все фильтры FFmpeg, которым не нужны другие библиотеки (без drawtext: ему нужен HarfBuzz, как и в порту без HARFBUZZ) |
| Протоколы | file и pipe: ни http, https, tcp, udp, rtmp, ftp, hls, concat, subfile, data, crypto |
| Сборка | FFmpeg 9.0.2 из его порта FreeBSD (дистфайлы и патчи порта), с libx264, dav1d и libwebp из `azbsd`, слинкованными статически: ничего из `/usr/local/lib`; `-O3 -pipe -march=<уровень> -fstack-protector-strong -fno-strict-aliasing`, LTO, PIE, RELRO, BIND_NOW |

На сервере с репозиторием azbsd:

```sh
pkg install -r azbsd ffmpeg
ffmpeg -hide_banner -version
```

В настройках сайтов остаются `/usr/local/bin/ffmpeg` и `/usr/local/bin/ffprobe`.
azsupport/ports собирает его (свой порт `multimedia/ffmpeg` с `files/ffmpeg.conf` и свой
`tools/ffmpeg-build.sh`) и проверяет своим
`tools/ffmpeg-test.sh`: образцы всех контейнеров и кодеков,
которые принимают сайты (сделаны пакетом `ffmpeg` из FreeBSD), а также H.264 в 10 бит,
4:2:2 и 4:4:4 и MJPEG с фотоаппарата; конвертация сайтов, которая из каждого должна дать
H.264 в 8 бит 4:2:0; скриншоты, водяной знак, повёрнутое видео с телефона, склейка
через `-f concat -safe 0 -c copy` в mp4, mov и mkv (и VP9), копия VP9 в MP4, MPEG-TS
в `.mp4`, переупакованный в MP4 так, как yt-dlp чинит HLS-загрузку, тишина из
`-f lavfi -i anullsrc`, видео из картинок; отвергаются AVI, FLV, MPEG-PS, Ogg, MP3,
WAV, GIF, SubRip, HLS и скрипт concat с именем `.mp4`, и любой протокол, кроме file и
pipe.
[Проверка апстрима](#проверка-апстрима) следит за релизами FFmpeg, dav1d и libwebp и
за коммитами в их порты.

## ImageMagick 6 и 7 для видеосайтов

Пакеты `imagemagick67`, `imagemagick7` и `imagemagick6` из [репозитория azbsd](#пакеты-репозиторий-azbsd)
(до 17.12.2026 — `ImageMagick67`, `ImageMagick7` и `ImageMagick6`)
вместо пакетов портов, для видеосайтов на FreeBSD 15: программы в
`/usr/local/bin`, в `imagemagick67` ImageMagick 7 — `magick` и имена-ссылки на него (`convert`,
`identify`, `mogrify`, `composite`, …) и ImageMagick 6 — с 6 на конце (`convert6`,
`identify6`, `mogrify6`, `composite6`, …), оба сразу
(пакеты портов конфликтуют); `imagemagick7` и `imagemagick6` — каждый отдельно, под обычными именами: [`graphics/imagemagick7/files/imagemagick.conf`](https://github.com/azsupport/ports/blob/main/graphics/imagemagick7/files/imagemagick.conf) в azsupport/ports.
У ImageMagick 7 ещё есть статические библиотеки, заголовки и `MagickWand-config` в
`/usr/local/azbsd/static` — с ними линкуется imagick в `phpXY-static`. Как и FFmpeg, ImageMagick
определяет формат по содержимому файла, а часть его форматов выполняет код или
читает другие файлы (скрипты MVG и MSL, SVG, PostScript через Ghostscript, `text:` и
`@файл`); здесь собрано только нужное сайтам, и политика
[`graphics/imagemagick7/files/policy.xml`](https://github.com/azsupport/ports/blob/main/graphics/imagemagick7/files/policy.xml)
(`etc/ImageMagick-6/policy.xml`, `etc/ImageMagick-7/policy.xml`; сохраняются, если их
поменяли) разрешает только это.

| Что | Форматы |
|---|---|
| Читает и пишет | JPEG (mozjpeg), PNG, WebP, GIF, HEIC и AVIF (libheif с libde265 и dav1d; чтение), BMP (промежуточный файл скриншотов сайтов); `xc:`, `canvas:`, `label:`, `caption:` |
| Ещё | текст (FreeType; fontconfig с настройками и шрифтами системы, `/usr/local/etc/fonts`), цветовые профили (lcms2) |
| Не собрано | SVG, PDF, PostScript (без Ghostscript), RAW, EXR, JPEG 2000, JPEG XL, DjVu, WMF, TIFF, X11, Perl, подгружаемые модули, libxml2 (MSL, URL) |
| Политика | политика ImageMagick `websafe` с форматами выше: без внешних программ, без `@файл`, без чтения из `/etc` и через `../`, без стандартного ввода; картинки до 20000 точек в ширину и высоту, 1 ГиБ памяти, 120 секунд |
| Сборка | из портов FreeBSD (freebsd-ports от 04.11.2026), ImageMagick 7.1.2-35 и 6.9.13-60 — раньше портов, ради исправлений безопасности (08.11.2026), с `-O3 -pipe -march=<уровень> -fstack-protector-strong -fno-strict-aliasing`, PIE, RELRO, BIND_NOW; библиотеки из `azbsd` вшиты, из `/usr/local/lib` ничего |

На сервере с репозиторием azbsd:

```sh
pkg install -r azbsd imagemagick67
convert6 -version
magick -version
```

Затем в настройках сайтов указать `/usr/local/bin/convert6` и остальные имена с 6
(ImageMagick 6) или `/usr/local/bin/magick` и `/usr/local/bin/convert` (ImageMagick 7);
для текста по имени шрифта нужны пакет `fontconfig` и шрифты (например, `dejavu`), как
и пакетам портов. azsupport/ports собирает оба (свои порты `graphics/imagemagick6`, `graphics/imagemagick7` и
`graphics/imagemagick67` с `graphics/imagemagick7/files/imagemagick.conf` и свой
`tools/imagemagick-build.sh`) и проверяет своим `tools/imagemagick-test.sh`: образцы всех форматов
(сделаны пакетом `ImageMagick7` из FreeBSD), identify, миниатюры, WebP, анимации,
промежуточный BMP, водяной знак, текст, CMYK; отвергаются SVG, MVG, MSL, PostScript,
PDF, TIFF, MNG, `text:`, `label:@`, `-comment @`, `@файл`, `inline:`, URL, `/etc`, `../` и стандартный ввод.
[Проверка апстрима](#проверка-апстрима) следит за релизами ImageMagick 6 и 7 и их
библиотек и за коммитами в их порты.

## Как приходят обновления

[`.github/workflows/sync.yml`](.github/workflows/sync.yml) запускается каждый час и
вызывает [`tools/sync.sh`](tools/sync.sh):

1. находит коммит апстрима для каждой цели из
   [`freebsd/targets.conf`](freebsd/targets.conf) через `git ls-remote`;
2. пропускает цели, у которых ветка уже несёт этот коммит и тот же набор патчей;
3. иначе пересобирает `freebsd/<версия>`, собирает тарбол
   скриптом [`tools/makedist.sh`](tools/makedist.sh) (autoconf, bison и re2c из Ubuntu
   24.04) и публикует релизы.

Запуск можно сделать и вручную: на
https://github.com/azsupport/php-src/actions/workflows/sync.yml («Sync FreeBSD
branches») кнопкой **Run workflow**, по желанию с такими параметрами:

| Параметр | Что делает |
|---|---|
| `force` | пересобирает и перевыпускает, даже если апстрим не менялся |
| `targets` | только эти цели, например `7.4 8.4` (пусто — все) |
| `notes_only` | переписывает заметки текущих релизов, ничего не пересобирая (обычные запуски делают то же для актуальных целей) |

Полные заметки — в датированном релизе; `freebsd-<версия>-latest` ссылается на него.
Вторая сборка того же коммита апстрима в тот же день заменяет датированный релиз этого
дня. Локально: `tools/sync.sh --local` в клоне этого репозитория собирает ветки без
push.

### Проверка апстрима

Ежедневный workflow [`upstream-check.yml`](.github/workflows/upstream-check.yml) ищет
то, что веткам стоит взять. Каждая находка открывает одно issue с меткой `upstream`
([эти issue](https://github.com/azsupport/php-src/issues?q=label%3Aupstream)); само
ничего не применяется. За чем он следит — в
[`freebsd/upstream.conf`](freebsd/upstream.conf), а для пакетов azbsd — в файлах
[azsupport/ports](https://github.com/azsupport/ports), который их собирает:
[`azbsd/azbsd/files/deps.conf`](https://github.com/azsupport/ports/blob/main/azbsd/azbsd/files/deps.conf) (библиотеки `azbsd` и curl),
[`multimedia/ffmpeg/files/ffmpeg.conf`](https://github.com/azsupport/ports/blob/main/multimedia/ffmpeg/files/ffmpeg.conf) и
[`graphics/imagemagick7/files/imagemagick.conf`](https://github.com/azsupport/ports/blob/main/graphics/imagemagick7/files/imagemagick.conf)
(workflow берёт для них клон azsupport/ports). Новый релиз curl, его
библиотек, PCRE2 и библиотек и программ azbsd берётся, когда он есть в порту FreeBSD; раньше порта —
только если закрывает уязвимость, которая нас касается, или нашу ошибку (правило от
04.11.2026). Каждое issue о релизе пишет, что называют заметки к релизу (CVE и GHSA,
для релизов на GitHub), и остаётся открытым, пока версии нет в порту. Такая
библиотека или программа azbsd тогда собирается из файла релиза апстрима с патчами
порта (строка `take` в её файле, патчи проверяет
[`tools/deps-take-check.sh`](https://github.com/azsupport/ports/blob/main/tools/deps-take-check.sh) из azsupport/ports). Порты отслеживаются ради
патчей сборки и нужного для FreeBSD. Новый релиз расширения PECL берётся
сразу.

| Что ищет | Чего |
|---|---|
| Новые релизы | расширений PECL (`Makefile.pecl` их портов в azsupport/ports; теги репозиториев и PECL, сверяя с версиями PHP, которые поддерживает каждый релиз), curl, библиотек curl, PCRE2, библиотек `azbsd`, FFmpeg, ImageMagick 6 и 7 (теги репозиториев или каталог релизов) |
| Коммиты портов FreeBSD, которые меняют патчи или сборку | их портов, `lang/php8x` и портов из файлов azbsd, FFmpeg и ImageMagick в azsupport/ports (после их коммита портов) |
| Порт, в котором теперь есть версия строки `take` | библиотек и программ azbsd: строку можно убрать |
| Файлы релизов в distinfo порта, которых нет в бандле | портов curl и его библиотек (не пока бандл впереди порта) |
| Конец security-поддержки, начиная за 60 дней до него: ветка остаётся на последнем релизе, а исправления после него приходят нумерованными патчами с их источником | веток, которые собираются из тегов php-src и ещё поддерживаются (8.2 — 31.12.2026), с отметкой, есть ли у бэкпортов Remi Collet ветка для этой версии — один из источников этих патчей |
| Коммиты веток безопасности Remi Collet после того, до которого разобрана серия: разобрать в патчи | 5.6, 7.4 и 8.1 ([`freebsd/remi.conf`](freebsd/remi.conf)) |
| Коммиты Gentoo и OpenBSD (их патчи) | портов azsupport/ports, библиотек azbsd, PHP 8.x и расширений PECL (строки `gentoo` и `openbsd`, после дня их разбора) |
| Бюллетени Debian (DSA, DLA) и Extended LTS от Freexian (ELA); загрузки в Debian unstable пакетов, у которых нет живого апстрима (unzip, zip, libgd, libmcrypt, libxslt, t1lib, vsftpd, 3proxy) | того же, а для веток PHP — php7.0, php7.3, php7.4 (ELTS), php8.2, php8.4 Debian (строки `debian`) |
| Загрузки PHP в PPA Ондржея Сури и в Ubuntu с их changelog: исправления, которые они переносят в ветки без поддержки апстрима | 5.6, 7.4, 8.1 … 8.6 у Сури, php8.1 Ubuntu 22.04, php8.3 Ubuntu 24.04, php8.5 Ubuntu 26.04 (строки `sury` и `ubuntu`) |
| CVE в NVD, где названа библиотека без апстрима | t1lib (строки `cve`) |
| Коммиты ветки апстрима на GitHub после последнего разобранного: исправления нашего порта, который впереди своего порта FreeBSD | 3proxy, его LTS-ветка 0.9 (строки `github`) |
| Смена версии Python или Perl по умолчанию в дереве портов (`PYTHON_DEFAULT`, `PERL5_DEFAULT` в `Mk/bsd.default-versions.mk` main freebsd-ports): пакеты FreeBSD, собранные после неё, берут новую версию | `python312` и `perl5` из azsupport/ports под именами официальных пакетов (строки `default`: 3.12, 5.42) |
| Релиз расширения PECL для PHP, у которого ещё нет его порта (его `package.xml` или `composer.json` доходит до этого PHP или, без верхней границы, его CI тестирует его); загрузчик в архиве загрузчиков ionCube для FreeBSD | swoole и OpenSwoole для 8.6 (строки `support`); ionCube Loader для 8.6 (строка `archive`): 8.6 выходит без них, каждый придёт, когда он будет у апстрима (aZ, 07.12.2026) |

### Патчи совместимости сборки

Патчи, с которыми ветка просто собирается и работает на современной FreeBSD (и рядом со
сборками других версий), лежат в `freebsd/patches/<версия>/compat-*.patch` (формат git,
`-p1`, сверху строки `Description:` и `Origin:`). Они применяются всегда — коммитом
«Apply build compatibility patches» сразу после патчей портов — и перечислены в README
ветки и в заметках релиза; патч, который перестал применяться, роняет сборку, чтобы его
пересмотрели.

| Версия | Патч | Что исправляет |
|---|---|---|
| все | `compat-apache-module-name.patch` ([8.6](freebsd/patches/8.6/compat-apache-module-name.patch)) | `make install` кладёт модуль Apache в каталог модулей Apache как `libphpXY.so` (`libphp56.so`, `libphp74.so`, `libphp81.so` … `libphp86.so`) вместо `libphp5.so`, `libphp7.so` или `libphp.so`, чтобы сборки разных версий не затирали друг друга; `httpd.conf` не меняется, установка называет нужную ей строку `LoadModule` |
| 5.6 | [`compat-bison3.patch`](freebsd/patches/5.6/compat-bison3.patch) | парсеры, созданные bison 3.6+ (тарболы делаются на 3.8), сообщают только «syntax error» и сдвигают номера токенов `T_*`; теперь подробные ошибки и номера токенов тарбола 5.6.40 с php.net |
| 5.6 | [`compat-c99.patch`](freebsd/patches/5.6/compat-c99.patch) | clang 16+ (FreeBSD 14/15: clang 19) и gcc 14+ отвергают код до C99: проверки configure молча проваливались (нет `getaddrinfo` — нет разрешения имён IPv6; неверные типы `readdir_r` и `fopencookie`, ломавшие сборку; нет `pread`/`pwrite`; проверка GNU libiconv — сборка GCC теряла поддержку errno у iconv, …), а исходники не компилировались под GCC 16 (mbstring UTF-8-Mobile и ISO-2022-JP-KDDI, fileinfo, zip, zlib, заголовок процесса CLI, декодер сессий, wddx); результаты configure сверены с прогоном, где эти ошибки — предупреждения: `main/php_config.h` тот же |
| 5.6 | [`compat-freetype-pkgconfig.patch`](freebsd/patches/5.6/compat-freetype-pkgconfig.patch) | FreeType без `freetype-config`: находится через `pkg-config`, и встроенная GD собирается с FreeType, так что `imagettftext()` рисует |
| 5.6 | [`compat-gd-external.patch`](freebsd/patches/5.6/compat-gd-external.patch) | GD с системной libgd (`--with-gd=DIR`) как в 7.4: библиотеки из её `gdlib.pc`, так что и статическая `libgd.a` получает нужные ей самой библиотеки (раньше линковались только библиотеки опций GD); `imageantialias()` и с системной libgd, как в 7.2; XPM только с `--with-xpm-dir` (в libgd 2.1+ `gdImageCreateFromXpm` есть и без libXpm, и `gd.c` тогда требовал `X11/xpm.h`) |
| 5.6 | [`compat-libxml2.patch`](freebsd/patches/5.6/compat-libxml2.patch) | изменения API libxml2 2.12+ (FreeBSD 15.1: 2.15) |
| 5.6 | [`compat-oniguruma.patch`](freebsd/patches/5.6/compat-oniguruma.patch) | с установленным пакетом `oniguruma` (он нужен 7.4 и 8.x) его `oniguruma.h` заслонял встроенный, и `ext/mbstring` не компилировался |
| 5.6 | [`compat-openssl3.patch`](freebsd/patches/5.6/compat-openssl3.patch) | OpenSSL 3: legacy-провайдер, `tls://`, `OPENSSL_SSLV23_PADDING`, открытый ключ CSR |
| 7.4 | [`compat-c99.patch`](freebsd/patches/7.4/compat-c99.patch) | проверки configure, которые отвергают clang 16+ и gcc 14+ (`write(2)` в stdout, функции в отдельных библиотеках, реентерабельные функции времени, проверка GNU libiconv: сборка GCC принимала libiconv за неизвестный iconv и теряла поддержку errno) |
| 8.1, 8.2 | `compat-c99.patch` ([8.1](freebsd/patches/8.1/compat-c99.patch), [8.2](freebsd/patches/8.2/compat-c99.patch)) | проверка GNU libiconv в `ext/iconv`, где `printf` без `<stdio.h>`: gcc 14+ молча её проваливал, и модуль писал `ICONV_IMPL "unknown"`; как в php-src 8.3 |
| 7.4, 8.1 | `compat-curl-openssl3.patch` ([7.4](freebsd/patches/7.4/compat-curl-openssl3.patch), [8.1](freebsd/patches/8.1/compat-curl-openssl3.patch)) | libcurl с OpenSSL 3 принимался за старый OpenSSL (`HAVE_CURL_OLD_OPENSSL`, `curl.so` зря линковался с libssl и libcrypto): тестовая программа php-src 8.3 (b222c020bf, GH-13262), с `<stdio.h>`; в 8.2 она есть с 8.2.36 (dc5acdb — бэкпорт GH-13262 с `PHP_SETUP_OPENSSL`) |
| 7.4 | [`compat-openssl3.patch`](freebsd/patches/7.4/compat-openssl3.patch) | OpenSSL 3: legacy-провайдер, `OPENSSL_SSLV23_PADDING`, открытый ключ CSR |
| 7.4, 8.1, 8.2, 8.3 | `compat-freebsd-ifunc.patch` ([7.4](freebsd/patches/7.4/compat-freebsd-ifunc.patch), [8.1](freebsd/patches/8.1/compat-freebsd-ifunc.patch), [8.2](freebsd/patches/8.2/compat-freebsd-ifunc.patch), [8.3](freebsd/patches/8.3/compat-freebsd-ifunc.patch)) | кусок `ifunc` из патча `configure.ac` порта `lang/php83` (в портах 7.4, 8.1 и 8.2 такого куска нет; форк берёт его и для них, aZ 09.11.2026): configure проверяет атрибуты функций `ifunc` и `target` и на FreeBSD, где апстрим их пропускает, так что PHP выбирает свой SIMD-код под процессор при запуске (раньше с `-march=x86-64-v3` у crc32 в 8.1–8.3 не было PCLMUL, а у base64 в 8.3 — AVX-512; с `x86-64-v4` так же: PCLMUL нет ни в одном уровне, а AVX-512-вариант base64 8.3 собирает только с атрибутом `target`; с `x86-64-v2` у base64 не было ещё и AVX2, а в 8.3 и у mbstring; SIMD-код 7.4 весь входит в `x86-64-v3`, так что у 7.4 меняется только сборка v2). 8.4 делает эти проверки на FreeBSD 12+ сам; в 5.6 такого кода нет |
| 8.1, 8.2, 8.3, 8.4, 8.5, 8.6 | `compat-opcache-huge-code-pages.patch` ([8.1](freebsd/patches/8.1/compat-opcache-huge-code-pages.patch), [8.2](freebsd/patches/8.2/compat-opcache-huge-code-pages.patch), [8.3](freebsd/patches/8.3/compat-opcache-huge-code-pages.patch), [8.4](freebsd/patches/8.4/compat-opcache-huge-code-pages.patch), [8.5](freebsd/patches/8.5/compat-opcache-huge-code-pages.patch), [8.6](freebsd/patches/8.6/compat-opcache-huge-code-pages.patch)) | `opcache.huge_code_pages = 1` работает на FreeBSD 13 и новее: код PHP (исполняемый сегмент, в котором лежит исполнитель; находится через `dl_iterate_phdr()` по этому адресу) переносится на страницы 2 МБ физической памяти — анонимный объект largepage shm (`shm_create_largepage(3)`) ложится поверх кода одним `mmap(MAP_FIXED)`, только чтение и исполнение, они же — максимальные права: код ни в какой момент не доступен на запись, не бывает одновременно записываемым и исполняемым и не пропадает, в том числе при `kern.elf64.allow_wx=0`, а после переноса его не изменит ни отладчик, ни `mprotect()`. php-fpm и встроенный веб-сервер дают ядру освободить страницы 2 МБ (десятки миллисекунд на старте), CLI и CGI берут их, только если они свободны; нет таких страниц — PHP работает как без опции и пишет об этом только на уровне отладки (`opcache.log_verbosity_level=4`). Раньше: 8.5 и 8.6 при каждом старте CLI, CGI и FPM писали два предупреждения («executable base address not found», «program section not found»: программу они ищут по пустому имени объекта, какое даёт glibc, а динамический линкер FreeBSD — нет) и ничего не переносили; 8.1–8.4 не переносили ничего молча (код FreeBSD в `opcache.so` брал адреса своего буфера sysctl вместо адресов программы); а перенос php-src мапит код записываемым и исполняемым с `MAP_FIXED`, в чём FreeBSD с W^X отказывает уже после того, как сняла код. В 8.1–8.4 `configure` линкует программы с `-z max-page-size=2097152` на FreeBSD/amd64, как php-src делает на Linux (8.5 и 8.6 выравнивают себя сами): они грузятся по границе 2 МБ, и блок, в котором код кончается и где лежит исполнитель, переносится тоже; у 7.4 такого патча нет: код опции в пакетах azsupport не компилируется (`--disable-huge-code-pages` самого php-src; выигрыша на 7.4 замеры не показали, программы остаются на выравнивании 4 КБ с полной случайностью адреса загрузки); встроенный OPcache (`--enable-opcache-static`) пользуется тем же переносом |
| 8.5, 8.6 | `compat-opcache-ioncube-stream.patch` ([8.5](freebsd/patches/8.5/compat-opcache-ioncube-stream.patch), [8.6](freebsd/patches/8.6/compat-opcache-ioncube-stream.patch)) | OPcache берёт время файла, чей поток — не поток PHP (ionCube Loader даёт файлу свой, phar — поток поверх архива), по его пути: раньше он читал его как поток PHP, и `php -l` файла, закодированного ionCube, падал по SIGBUS с загруженным ionCube Loader. 8.5 и 8.6 встраивают OPcache; для 8.4 то же исправление — в порту `www/php84-opcache` azsupport/ports |

### Опции сборки

Опции этого форка (выше: встроенный OPcache и запрет загрузки расширений) — патчи в
`freebsd/patches/<версия>/feature-*.patch` (формат git, `-p1`, сверху строки
`Description:`, `Option:` и `Origin:`). Пока их опция configure не задана, они ничего не
меняют; применяются последними, по порядку имён, коммитом «Add the build options of
this fork» и перечислены в README ветки и в заметках релиза. Патч, который перестал
применяться, роняет сборку.

### Бэкпорты

Исправления безопасности, которых нет в релизе апстрима, из которого собрана ветка, — патчи
в формате git (`-p1`, сверху строки `Description:` и `Origin:`) в
`freebsd/patches/<версия>/backport-*.patch`. Они применяются одним коммитом «Backport security
fixes» и перечислены в README ветки и в заметках релиза. Патч, который накладывается в обратную
сторону (то же изменение уже есть в релизе апстрима или в патче перед ним), пропускается сам.

Для 5.6, 7.4 и 8.1, которые php-src больше не выпускает, это исправления, вышедшие после
последнего релиза: нумерованная серия `backport-NNN-*.patch` из коммитов php-src и веток, которые
продолжили эту версию, среди них — ветки Remi Collet (`Via:` называет его коммиты), в порядке
выхода, у каждого в строке `Origin:` назван источник его кода; после них — наши исправления и те,
которых нет в серии. Коммиты веток Remi после того, до которого разобрана серия
([`freebsd/remi.conf`](freebsd/remi.conf)), открывают issue [проверки апстрима](#проверка-апстрима):
их разбирают в следующие патчи, сравнив код против кода с нашим, где наш патч закрывает то же, и
строка версии в `freebsd/remi.conf` сдвигается.

Для версий, которые php-src ещё выпускает, бэкпорт временный: исправление, которого ещё нет в
релизе, уходит само, когда собран релиз, в котором оно есть.

### Токен

Workflow делает push секретом репозитория `SYNC_TOKEN`, если он есть: это
fine-grained personal access token для этого репозитория (он может обслуживать и другие
репозитории владельца) с правами **Contents** и **Workflows** на чтение и запись. Иначе
используется стандартный `GITHUB_TOKEN`, но ему может быть запрещено пушить историю
апстрима, которая трогает `.github/workflows`, так что без `SYNC_TOKEN` часть обновлений
веток `freebsd/8.x` могла бы отклоняться.

## Авторы и лицензии

- Этот форк (ветки, выбор патчей портов FreeBSD, тарболы релизов и инструменты):
  [aZsupport.com](https://azsupport.com) — аренда, настройка и администрирование
  выделенных веб-серверов на FreeBSD и Linux с 2004 года, с ежемесячным сопровождением
  (мониторинг 24/7, обновления безопасности, резервные копии) для проектов, где простой
  стоит денег.
- PHP: PHP Group, лицензия PHP (см. `LICENSE` в каждой ветке исходников).
- Бэкпорты безопасности для веток без поддержки, один из источников патчей 5.6, 7.4 и 8.1
  (у каждого свой назван в строках `Origin:` и `Via:`): Remi Collet и другие, кто работает в
  [remicollet/php-src-security](https://github.com/remicollet/php-src-security).
- Патчи портов FreeBSD: мейнтейнеры портов FreeBSD, BSD-2-Clause.
- Пакеты azbsd: у каждой программы и библиотеки своя лицензия, она в пакете
  (`/usr/local/share/licenses/<пакет>/`, `/usr/local/azbsd/LICENSES/`); FFmpeg с x264 —
  GPL версии 2 или новее.
- Инструменты в этой ветке: BSD-2-Clause, см. [LICENSE](LICENSE).
