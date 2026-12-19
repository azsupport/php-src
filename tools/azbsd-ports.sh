#!/bin/sh
# azbsd-ports.sh - build PHP of this fork as a package of pkg (phpXY-static, in the
# place of phpXY of the ports), and choose what goes into it with dialogs, the
# way the FreeBSD ports do it with "make config": the options of lang/phpXY and
# www/mod_phpXY, the extensions of phpXY-extensions plus the PECL extensions of
# azsupport/ports, and the options of single extensions. Unlike the ports, all of it
# is built into one PHP. What needs what is checked as you choose (an extension
# that another one needs is turned on, two that cannot go together are refused),
# from the sources of every branch. An extension with a screen of its own (the
# libcurl of curl, the drivers of PDO) is marked ---> in the list: its screen
# follows the list when it is on, and the button Options of the list opens the
# screen of the item under the cursor at once.
#
# The script stands alone: fetched by itself onto a server (fetch
# https://github.com/azsupport/php-src/releases/download/azbsd-ports/azbsd-ports.sh, the
# copy with its version: the top line of every screen and --version show it), it
# takes the source of the branch from the release freebsd-X.Y-latest of the fork
# (its SHA-256 checked), and the static libraries PHP is linked with (azbsd, with
# the curl of PHP, and imagemagick7 for imagick: their static tree
# /usr/local/azbsd/static) from the repository azbsd of azsupport/ports
# (/usr/local/etc/pkg/repos/azbsd.conf: --repo writes it), builds PHP with the
# choices, makes the package phpXY-static of it (which depends on those packages)
# and offers to install it. Inside a PHP source tree it builds that one.
#
# Until 13.12.2026 it was azsupport-ports.sh, the file of the release azsupport-ports,
# with the repository azsupport (azsupport.conf, the package azsupport,
# /usr/local/azsupport): a server of that repository moves to azbsd when the release
# azbsd of its level is there (repo_migrate below: azbsd.conf, azsupport.conf with
# enabled: no; pkg upgrade -r azbsd then moves the packages), and the choices saved under
# that name are read.
#
# Usage (FreeBSD /bin/sh; from csh run it with sh), inside the PHP source tree or not:
#   sh azbsd-ports.sh                      outside a PHP source tree: the packages of the
#                                   repository azbsd (curl, ffmpeg, imagemagick6 and 7,
#                                   graphicsmagick, mc, yt-dlp; azbsd; per version of PHP
#                                   the core phpXY with its Apache module apache24-phpXY
#                                   and its packages phpXY-<module>, or
#                                   phpXY-static), each the ready one (Options:
#                                   what it is built with) or, for phpXY-static,
#                                   built here with your options;
#                                   inside one: the menu for the branch of this tree
#   sh azbsd-ports.sh 8.4                  the menu for that branch (outside a tree)
#   sh azbsd-ports.sh --reset              start from the defaults, not the saved choices
#   sh azbsd-ports.sh --template=NAME      start from a template (roundcube: php-fpm for
#                                   Roundcube), not from the saved choices
#   sh azbsd-ports.sh --batch [+ID -ID ID=value ...]
#                                   no dialogs: the saved choices (or the defaults),
#                                   items turned on (+GD, +REDIS.LZ4) or off (-CGI),
#                                   values typed in (PREFIX=/usr/local,
#                                   MYSQL_SOCK=/tmp/mysql.sock, MYSQL_SOCK= for none)
#   sh azbsd-ports.sh --batch --build [--install] ...
#                                   also build the package phpXY-static (and
#                                   install it)
#   sh azbsd-ports.sh --repo               write /usr/local/etc/pkg/repos/azbsd.conf (the
#                                   repository of the FreeBSD of this server, by
#                                   the variables of pkg, and of the x86-64 level
#                                   of this CPU, with the public key), the line
#                                   PKG_RWHICH_DATABASE = NO into
#                                   /usr/local/etc/pkg.conf when it has none, and
#                                   pkg update -r azbsd; it says the release, the
#                                   level and why, and the SHA-256 of the key;
#                                   a repository azsupport of before 13.12.2026 is
#                                   turned off (enabled: no in azsupport.conf)
#   sh azbsd-ports.sh --list               the items of the branch, with their state, the
#                                   values and the templates
#   sh azbsd-ports.sh --version            the version of this copy (its revision: the
#                                   number of commits that changed it, the last
#                                   of them, its date)
#   sh azbsd-ports.sh --package <branch> <source tree> <stage> <configure script>
#                                   the package phpXY-static of a build make
#                                   install put into the stage (the build test,
#                                   tools/build-test.sh); the package file on stdout
#
# The menu first asks where to start: what it found (below) or a template, a set
# of choices for one application; the main menu has it again ("Templates"). A
# template turns its items on and the rest of the SAPIs and extensions it names
# off, the others keep their defaults; what its items need is turned on as well.
#
# It writes ./config.menu.sh (OUT=/path/file.sh to change): ./configure with the
# chosen options and the environment of our builds, the same form as the
# config.installed.sh of config-check.sh. When ./config.installed.sh is there
# (INSTALLED=/path to change), the menu starts from what that build has, and its
# environment and its other options (layout, php.ini paths, --build) are kept;
# the menu decides the SAPI, the build options, the extensions and the values
# typed in: the directory to install into (PREFIX, /usr/local as the ports; the
# other paths of that build inside its old directory move along, a build in
# /usr/local/phpXY moves to /usr/local) and the MySQL socket (MYSQL_SOCK, with a
# MySQL extension). Without it: our base build (--disable-all, CLI and OPcache, nothing
# else) and the compiler flags of every build (-march of /etc/make.conf). Two
# options of this fork are on by default, also for a config.installed.sh of a
# build made before them: OPcache built into PHP (--enable-opcache-static) and no
# extensions loaded at run time (--disable-extension-loading).
#
# The PECL extensions are not in the release tarball: they are ports of their own in
# azsupport/ports. With one of them on, the script runs tools/pecl.sh (put next to it:
# beside this script, else that of the release azbsd-ports or of the fork): before
# ./configure it fetches each from the archive its port names, checks its SHA-256,
# applies the patches of the port into ext/<name> and runs ./buildconf --force, which
# needs autoconf (pkg install autoconf); after ./configure it checks that each is built
# in, and the build stops with the reason when one is not (after make also php -m).
# Without PECL extensions nothing more is needed than cc and make.
#
# PHP goes into /usr/local next to the other versions, as ImageMagick 6 and 7 do
# there: the programs with the version at the end (bin/php84, bin/phpize84,
# bin/php-config84, bin/php-cgi84, sbin/php-fpm84; --program-suffix=84), its own
# directories with the version (etc/php84: php.ini, php-fpm.conf, php-fpm.d/;
# lib/php84, include/php84, share/php84), the Apache module as
# libexec/apache24/libphp84.so of Apache. With azbsd installed, the libraries
# are the static ones of its static tree /usr/local/azbsd/static
# (tools/config-check.sh with PHPDEPS=/usr/local/azbsd/static, as for a
# config.installed.sh of it; imagick with static/bin/MagickWand-config of the
# package ImageMagick7), so php, php-fpm and libphp84.so need no library of
# /usr/local/lib. The package phpXY-static (origin azbsd/phpXY-static; it takes the
# place of phpXY of the repository azbsd of azsupport/ports, the port lang/phpXY with
# one package per module: per version pkg installs one of the two, they have the
# same files) has, with FPM, the rc.d
# script /usr/local/etc/rc.d/php_fpm84 (that of lang/php84, for this
# version: php_fpm84_enable, /var/run/php-fpm84.pid), php-fpm.conf and
# php-fpm.d/www.conf (the pool on /var/run/php-fpm84.sock), so that several
# versions of php-fpm run at once; php.ini (php.ini-production) and the config
# files are kept when changed (@config); with the Apache module,
# modules.d/280_mod_php84.conf.sample (each Apache instance loads the module of
# one version). Its annotation "mode" is static.
#
# The choices are saved as the ports save theirs, in
# /var/db/azbsd-ports/phpXY.options (AZBSD_PORTS_DB to change; when there are none, those
# of azsupport-ports.sh, its name until 13.12.2026, in /var/db/azsupport-ports, else those
# of php-menu.sh in /var/db/php-menu are read), and are the start of the next
# run. Dialogs: bsddialog (FreeBSD 14 and later), else dialog (FreeBSD 13);
# DIALOG=/path/to/one to choose.

set -u
BRANCHES="5.6 7.4 8.1 8.2 8.3 8.4 8.5"
out="${OUT:-./config.menu.sh}"
installed="${INSTALLED:-./config.installed.sh}"
db="${AZBSD_PORTS_DB:-/var/db/azbsd-ports}"
mk_conf="${MAKE_CONF:-/etc/make.conf}"
TAB="$(printf '\t')"

die() { echo "azbsd-ports: $*" >&2; exit 2; }

# The version of this file. The workflow azbsd-ports.yml writes these lines into the
# copy of the release azbsd-ports: the revision (the number of commits that changed
# this file, under its earlier names too), the last of those commits and its time (in
# seconds since 1970, shown in the time zone of the server). In a checkout of the
# fork git gives them; a copy of master has none.
AZBSD_PORTS_REV=""
AZBSD_PORTS_COMMIT=""
AZBSD_PORTS_TIME=""
if [ -z "$AZBSD_PORTS_COMMIT" ] && command -v git >/dev/null 2>&1 &&
    [ "$(git -C "$(dirname "$0")" rev-parse --is-inside-work-tree 2>/dev/null)" = true ]; then
    _d="$(dirname "$0")"; _f="$(basename "$0")"
    AZBSD_PORTS_COMMIT="$(git -C "$_d" log -1 --format=%h -- "$_f" 2>/dev/null)"
    if [ -n "$AZBSD_PORTS_COMMIT" ]; then
        AZBSD_PORTS_TIME="$(git -C "$_d" log -1 --format=%ct -- "$_f" 2>/dev/null)"
        # a shallow clone has not all the commits to count
        [ "$(git -C "$_d" rev-parse --is-shallow-repository 2>/dev/null)" = true ] ||
            AZBSD_PORTS_REV="r$(git -C "$_d" log --follow --format=%h -- "$_f" 2>/dev/null | wc -l | tr -d ' ')"
        git -C "$_d" diff --quiet HEAD -- "$_f" 2>/dev/null || AZBSD_PORTS_COMMIT="$AZBSD_PORTS_COMMIT+changed"
    fi
fi
# "r58 (163d3c28d, 04.11.2026 23:30 CET)"; the short one for the top line of the screens
menu_date() { date -r "$1" "$2" 2>/dev/null || date -d "@$1" "$2" 2>/dev/null; }
if [ -n "$AZBSD_PORTS_COMMIT" ]; then
    AZBSD_PORTS_VERSION="${AZBSD_PORTS_REV:+$AZBSD_PORTS_REV }($AZBSD_PORTS_COMMIT, $(menu_date "${AZBSD_PORTS_TIME:-0}" '+%d.%m.%Y %H:%M %Z'))"
    AZBSD_PORTS_SHORT="${AZBSD_PORTS_REV:+$AZBSD_PORTS_REV }$AZBSD_PORTS_COMMIT $(menu_date "${AZBSD_PORTS_TIME:-0}" '+%d.%m.%Y %H:%M')"
else
    AZBSD_PORTS_VERSION="(no version: not the copy of the release azbsd-ports)"
    AZBSD_PORTS_SHORT="(no version)"
fi
AZBSD_PORTS_SITES="azbsd.com  azsupport.com  github.com/azsupport"
# js <string>: the string as a string of JSON
js() { printf '"%s"' "$(printf '%s' "$1" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g' -e "s/$TAB/\\\\t/g")"; }

# --- data (tools/configure/menu.py of azsupport writes it) ---
menu_data() {
    cat <<'EOF'
*	S	000	core	check	-	-	PHP %B: build options (OPcache is always built)
*	S	001	ext	check	-	-	PHP %B: extensions, built into PHP
*	S	014	pdo	check	PDO	-	PDO: drivers
*	S	003	curl	radio	CURL	-	curl: which libcurl
*	S	012	openssl	check	OPENSSL	-	OpenSSL options
*	S	009	mbstring	check	MBSTRING	-	mbstring options
5.6	S	006	hash	check	HASH	-	hash options
*	S	004	dba	check	DBA	-	DBA handlers
*	S	008	ldap	check	LDAP	-	LDAP options
5.6-8.3	S	007	imap	check	IMAP	-	IMAP options
*	S	015	readline	radio	READLINE	-	readline for php -a: which library
*	S	016	redis	check	REDIS	-	phpredis options
*	S	011	memcached	check	MEMCACHED	-	php-memcached options
*	S	010	memcache	check	MEMCACHE	-	php-memcache options
*	I	core	000	CLI	1	-	--disable-cli	Build CLI version	bin/php: scripts, cron, composer; config-check.sh runs it
*	I	core	001	APACHE	0	--with-apxs2=/usr/local/sbin/apxs	-	Apache 2 module mod_php (www/mod_phpXY)	libexec/apache24/libphpXY.so (libphp84.so: named after the version, LoadModule must name it); a non-ZTS module needs the prefork MPM
*	I	core	002	FPM	0	--enable-fpm --with-fpm-user=www --with-fpm-group=www --localstatedir=/var	-	Build FPM version	sbin/php-fpm; pid and error_log relative to /var
*	I	core	003	CGI	0	--enable-cgi	--disable-cgi	Build CGI version	bin/php-cgi: FastCGI without FPM, suPHP, mod_fcgid
*	I	core	004	EMBED	0	--enable-embed	-	Build embedded library	libphp for programs that embed PHP; only if one links with it
5.6	I	core	005	PHPDBG	0	--enable-phpdbg	-	Interactive PHP debugger	bin/phpdbg; off by default in 5.6
*	I	core	009	DEBUG	0	--enable-debug	-	Build with debugging support	slow; for developers
*	I	core	010	DTRACE	0	--enable-dtrace	-	Build with DTrace probes	the ports turn it on in 7.4 and later; not needed on a web server
*	I	core	011	IPV6	1	-	--disable-ipv6	IPv6 protocol support	on by default in PHP (the ports turn it off)
5.6	I	core	012	ZSIGNALS	1	--enable-zend-signals	--disable-zend-signals	Zend signal handling	a timeout (max_execution_time) waits until the memory manager is done instead of breaking into it; on by default from PHP 7.1, off in 5.6 and in the ports
5.6-8.4	I	core	014	OPCACHE_STATIC	1	--enable-opcache-static	-	OPcache built into PHP	option of the fork, as PHP 8.5 does it: no opcache.so, no zend_extension line (zend_extension=opcache.so is skipped); off: opcache.so
*	I	core	015	NODL	1	--disable-extension-loading	-	Load no extensions at run time	option of the fork: extension=, zend_extension= and dl() refused with a warning, a line for a built-in extension skipped; everything is built in
5.6	I	core	016	PCRE	0	--with-pcre-regex=/usr/local	-	Use system pcre instead of bundled one	the bundled PCRE 8.45 is the last release: not needed (package pcre)
*	I	ext	001	BCMATH	0	--enable-bcmath	-	bc style precision math functions	-
*	I	ext	002	BZ2	0	--with-bz2	-	bzip2 library support	bzip2 of the base system
*	I	ext	003	CALENDAR	0	--enable-calendar	-	calendar conversion support	-
*	I	ext	004	CTYPE	0	--enable-ctype	-	ctype functions	-
*	I	ext	005	CURL	0	-	-	CURL support	which libcurl: next screen
*	I	ext	006	DBA	0	--enable-dba	-	dba support	handlers: next screen
*	I	ext	007	DOM	0	--enable-dom	-	DOM support	-
*	I	ext	008	ENCHANT	0	--with-enchant=/usr/local	-	Enchant spelling support	package enchant2
*	I	ext	010	EXIF	0	--enable-exif	-	EXIF support	photo orientation and metadata (WordPress)
*	I	ext	012	FILEINFO	0	--enable-fileinfo	-	fileinfo support	mime types of uploads; magic database built in
*	I	ext	013	FILTER	0	--enable-filter	-	input filter support	-
*	I	ext	014	FTP	0	--enable-ftp	-	FTP support	-
5.6	I	ext	015	GD	0	--with-gd=/usr/local --with-png-dir=/usr/local --with-freetype-dir=/usr/local	-	GD library support	package libgd, its formats
*	I	ext	016	GEARMAN	0	--with-gearman=/usr/local	-	Gearman client and worker (gearman, PECL)	libgearman of the package gearmand or gearmand-openssl of azsupport/ports
*	I	ext	017	GETTEXT	0	--with-gettext=/usr/local	-	gettext library support	package gettext-runtime
*	I	ext	018	GMAGICK	0	--with-gmagick=/usr/local	-	GraphicsMagick image library (Gmagick, PECL)	package GraphicsMagick; not with imagick
*	I	ext	019	GMP	0	--with-gmp=/usr/local	-	GNU MP support	package gmp
5.6	I	ext	020	HASH	1	--enable-hash	-	HASH Message Digest Framework	built in from PHP 7.4; mhash: next screen
*	I	ext	021	ICONV	0	--with-iconv=/usr/local	-	iconv support	GNU libiconv (package libiconv): //TRANSLIT as on Linux
*	I	ext	022	IGBINARY	1	--enable-igbinary	-	Binary serializer (igbinary, PECL)	-
*	I	ext	023	IMAGICK	0	--with-imagick=/usr/local	-	ImageMagick image library (Imagick, PECL)	package ImageMagick7
5.6-8.3	I	ext	024	IMAP	0	--with-imap=/usr/local	-	IMAP support	package cclient (built with SSL)
5.6	I	ext	025	INTERBASE	0	--with-interbase=/usr/local	-	Interbase 6 database support (Firebird)	Firebird client package (firebirdNN-client)
5.6	I	ext	026	INTL	0	--enable-intl --with-icu-dir=/usr/local	-	Internationalization(ICU)	package icu; PHP 5.6 with ICU 7x is untested
5.6-7.4	I	ext	027	JSON	1	--enable-json	-	JavaScript Object Serialization support	built in from PHP 8.0
*	I	ext	028	LDAP	0	--with-ldap=/usr/local	-	OpenLDAP support	package openldap26-client
5.6	I	ext	029	LIBXML	0	--enable-libxml --with-libxml-dir=/usr/local	-	libxml2 support (needed by the XML extensions)	package libxml2
5.6	I	ext	030	MBSTRING	0	--enable-mbstring	-	multibyte string support	oniguruma built in
5.6	I	ext	031	MCRYPT	0	--with-mcrypt=/usr/local	-	Encryption support	package libmcrypt
*	I	ext	032	MEMCACHE	0	--enable-memcache	-	memcache client, the old one (PECL)	-
*	I	ext	033	MEMCACHED	1	--enable-memcached --with-libmemcached-dir=/usr/local	-	memcached client on libmemcached (PECL)	package libmemcached
5.6	I	ext	034	MSSQL	0	--with-mssql=/usr/local	-	MS-SQL database support	package freetds
5.6	I	ext	035	MYSQL	0	--with-mysql	-	MySQL database support	on mysqlnd: no MySQL client needed
5.6	I	ext	036	MYSQLI	0	--with-mysqli	-	MySQLi database support	on mysqlnd: no MySQL client needed
*	I	ext	037	ODBC	0	--with-unixODBC=/usr/local	-	ODBC support	package unixODBC
5.6	I	ext	038	OPENSSL	0	--with-openssl=/usr	-	SSL/TLS support via OpenSSL	OpenSSL of the base system
*	I	ext	040	PCNTL	0	--enable-pcntl	-	pcntl support (CLI only)	CLI only: daemons and queue workers
*	I	ext	041	PDO	0	--enable-pdo	-	PHP Data Objects Interface (PDO)	drivers (MySQL, PostgreSQL, SQLite, ...): next screen
*	I	pdo	042	PDO_DBLIB	0	--with-pdo-dblib=/usr/local	-	PDO DBLIB-DB driver	package freetds
*	I	pdo	043	PDO_FIREBIRD	0	--with-pdo-firebird=/usr/local	-	PDO Firebird driver	Firebird client package (firebirdNN-client)
5.6	I	pdo	044	PDO_MYSQL	0	--with-pdo-mysql	-	PDO MySQL driver	on mysqlnd: no MySQL client needed
*	I	pdo	045	PDO_ODBC	0	--with-pdo-odbc=unixODBC,/usr/local	-	PDO ODBC driver	package unixODBC
5.6	I	pdo	046	PDO_PGSQL	0	--with-pdo-pgsql=/usr/local	-	PDO PostgreSQL driver	PostgreSQL client package (postgresqlNN-client)
5.6	I	pdo	047	PDO_SQLITE	0	--with-pdo-sqlite	-	PDO sqlite driver	SQLite built in
5.6	I	ext	048	PGSQL	0	--with-pgsql=/usr/local	-	PostgreSQL database support	PostgreSQL client package (postgresqlNN-client)
*	I	ext	049	PHAR	0	--enable-phar	-	phar support	needed by composer
*	I	ext	050	POSIX	0	--enable-posix	-	POSIX-like functions	posix_*: CLI scripts, composer
5.6-8.3	I	ext	051	PSPELL	0	--with-pspell=/usr/local	-	pspell support	package aspell
*	I	ext	052	READLINE	0	-	-	readline support (CLI only)	only for php -a; library: next screen
5.6	I	ext	053	RECODE	0	--with-recode=/usr/local	-	recode support	package recode
*	I	ext	054	REDIS	1	--enable-redis	-	Redis client (phpredis, PECL)	serializers, compression, sessions: next screen
*	I	ext	055	SESSION	1	--enable-session	-	session support	needed by almost every site
*	I	ext	056	SHMOP	0	--enable-shmop	-	shmop support	-
*	I	ext	057	SIMPLEXML	0	--enable-simplexml	-	simplexml support	-
*	I	ext	058	SNMP	0	--with-snmp=/usr/local	-	SNMP support	package net-snmp
*	I	ext	059	SOAP	0	--enable-soap	-	SOAP support	-
*	I	ext	060	SOCKETS	0	--enable-sockets	-	sockets support	-
5.6	I	ext	062	SQLITE3	0	--with-sqlite3	-	sqlite3 support	SQLite built in
*	I	ext	063	SSH2	0	--with-ssh2=/usr/local	-	SSH2, SCP and SFTP functions (ssh2, PECL)	package libssh2
5.6	I	ext	065	SYBASE_CT	0	--with-sybase-ct=/usr/local	-	Sybase database support	package freetds
*	I	ext	066	SYSVMSG	0	--enable-sysvmsg	-	System V message support	-
*	I	ext	067	SYSVSEM	0	--enable-sysvsem	-	System V semaphore support	-
*	I	ext	068	SYSVSHM	0	--enable-sysvshm	-	System V shared memory support	-
*	I	ext	069	TIDY	0	--with-tidy=/usr/local	-	TIDY support	package tidy-html5
*	I	ext	070	TOKENIZER	0	--enable-tokenizer	-	tokenizer support	needed by composer packages, Laravel, Symfony
5.6	I	ext	071	WDDX	0	--enable-wddx	-	WDDX support (implies XML)	removed from PHP in 7.4
*	I	ext	072	XML	0	--enable-xml	-	XML support	-
*	I	ext	073	XMLREADER	0	--enable-xmlreader	-	XMLReader support	-
5.6-7.4	I	ext	074	XMLRPC	0	--with-xmlrpc	-	XMLRPC-EPI support	removed from PHP in 8.0
*	I	ext	075	XMLWRITER	0	--enable-xmlwriter	-	XMLWriter support	-
5.6	I	ext	076	XSL	0	--with-xsl=/usr/local	-	XSL support (Implies DOM)	package libxslt
5.6	I	ext	077	ZIP	0	--enable-zip	-	ZIP support	libzip built in
5.6	I	ext	078	ZLIB	0	--with-zlib=/usr	-	ZLIB support	zlib of the base system
*	I	curl	000	CURL.BUNDLED	1	--with-curl=bundled	-	curl bundled in the fork, built into PHP	static, with the OpenSSL of the build (3.0 or later: FreeBSD 14 and later) and its own c-ares, nghttp2, brotli, zstd, libidn2, libpsl; of pkg only public_suffix_list, the Public Suffix List libpsl reads at run time (none built in)
*	I	curl	001	CURL.SYSTEM	0	--with-curl=/usr/local	-	libcurl of ftp/curl, as the ports	package curl; for FreeBSD 13 with OpenSSL 1.1.1 in base
*	I	openssl	000	OPENSSL.LEGACY	1	--with-openssl-legacy-provider	-	Load the OpenSSL legacy provider	RC4, Blowfish, DES, CAST5, MD4 with OpenSSL 3 (sites that encrypt with RC4)
*	I	openssl	001	OPENSSL.SYSCIPHERS	0	--with-system-ciphers	-	Use the system default cipher list	instead of the list hardcoded in PHP
5.6	I	mbstring	000	MBSTRING.REGEX	1	-	--disable-mbregex	Enable multibyte regex support	mb_ereg_*; 5.6 has oniguruma built in
5.6	I	hash	000	HASH.MHASH	1	--with-mhash	-	mhash compatibility functions (mhash_*)	no library; the php56-hash port had it
*	I	dba	000	DBA.CDB	1	-	--without-cdb	cdb database support	built in
*	I	dba	001	DBA.INIFILE	1	-	--disable-inifile	INI file support	built in
*	I	dba	002	DBA.FLATFILE	1	-	--disable-flatfile	flatfile support	built in
*	I	dba	003	DBA.DB4	0	--with-db4=/usr/local	-	Berkeley DB4 support	package db18
*	I	dba	004	DBA.GDBM	0	--with-gdbm=/usr/local	-	GDBM database support	package gdbm
*	I	dba	005	DBA.QDBM	0	--with-qdbm=/usr/local	-	QDBM database support	package qdbm
*	I	dba	006	DBA.TOKYO	0	--with-tcadb=/usr/local	-	Tokyo Cabinet database support	package tokyocabinet
*	I	ldap	000	LDAP.SASL	0	--with-ldap-sasl	-	SASL authentication support	package cyrus-sasl
5.6-8.3	I	imap	000	IMAP.SSL	1	--with-imap-ssl=/usr	-	IMAP over SSL	OpenSSL of base
*	I	readline	000	READLINE.READLINE	1	--with-readline=/usr/local	-	GNU readline (devel/readline)	package readline
*	I	readline	001	READLINE.LIBEDIT	0	--with-libedit	-	libedit (as the ports of 8.x)	package libedit
*	I	redis	000	REDIS.SESSION	1	-	--disable-redis-session	Sessions in Redis (session.save_handler=redis)	-
*	I	redis	002	REDIS.IGBINARY	1	--enable-redis-igbinary	-	Build with Igbinary serializer	-
*	I	redis	005	REDIS.LZF	0	--enable-redis-lzf --with-liblzf	-	Build with lzf support	package liblzf
*	I	memcached	000	MEMCACHED.SESSION	1	-	--disable-memcached-session	Sessions in memcached	-
*	I	memcached	001	MEMCACHED.IGBINARY	1	--enable-memcached-igbinary	-	Binary serializer support	-
*	I	memcached	002	MEMCACHED.JSON	0	--enable-memcached-json	-	JSON serializer support	needs the json extension (5.6, 7.4)
*	I	memcached	003	MEMCACHED.PROTOCOL	0	--enable-memcached-protocol	-	MemcachedServer class (protocol)	package libevent; the port builds it
*	I	memcached	004	MEMCACHED.SASL	0	-	--disable-memcached-sasl	SASL authentication support	package cyrus-sasl; on by default in php-memcached and the port
*	I	memcache	000	MEMCACHE.SESSION	1	-	--disable-memcache-session	Sessions in memcache	-
5.6	R	DOM	LIBXML	ext/dom/config.m4:16 AC_MSG_ERROR, ext/dom/config.m4:34 PHP_ADD_EXTENSION_DEP
5.6	R	GD	ZLIB	ext/gd/config.m4: PNG is always on, and "PNG support requires ZLIB" (the zlib extension finds it)
5.6	R	MEMCACHE.SESSION	SESSION	ext/memcache/config9.m4:98 PHP_ADD_EXTENSION_DEP
5.6	R	MEMCACHED.IGBINARY	IGBINARY	ext/memcached/config.m4:250 PHP_ADD_EXTENSION_DEP, ext/memcached/php_memcached.c:4177 ZEND_MOD_REQUIRED
5.6-7.4	R	MEMCACHED.JSON	JSON	php_json_encode of the json extension
5.6	R	MEMCACHED.SESSION	SESSION	ext/memcached/config.m4:236 PHP_ADD_EXTENSION_DEP, ext/memcached/php_memcached.c:4174 ZEND_MOD_REQUIRED
5.6-8.4	R	NODL	OPCACHE_STATIC	opcache.so could not be loaded
5.6	R	PDO_DBLIB	PDO	ext/pdo_dblib/config.m4:11 AC_MSG_ERROR, ext/pdo_dblib/config.m4:85 PHP_ADD_EXTENSION_DEP, ext/pdo_dblib/pdo_dblib.c:44 ZEND_MOD_REQUIRED
5.6	R	PDO_FIREBIRD	PDO	ext/pdo_firebird/config.m4:64 PHP_ADD_EXTENSION_DEP, ext/pdo_firebird/config.m4:8 AC_MSG_ERROR, ext/pdo_firebird/pdo_firebird.c:39 ZEND_MOD_REQUIRED
5.6	R	PDO_MYSQL	PDO	ext/pdo_mysql/config.m4:150 PHP_ADD_EXTENSION_DEP, ext/pdo_mysql/config.m4:18 AC_MSG_ERROR, ext/pdo_mysql/pdo_mysql.c:228 ZEND_MOD_REQUIRED
5.6	R	PDO_ODBC	PDO	ext/pdo_odbc/config.m4:172 PHP_ADD_EXTENSION_DEP, ext/pdo_odbc/config.m4:41 AC_MSG_ERROR, ext/pdo_odbc/pdo_odbc.c:42 ZEND_MOD_REQUIRED
5.6	R	PDO_PGSQL	PDO	ext/pdo_pgsql/config.m4:12 AC_MSG_ERROR, ext/pdo_pgsql/config.m4:121 PHP_ADD_EXTENSION_DEP, ext/pdo_pgsql/pdo_pgsql.c:52 ZEND_MOD_REQUIRED
5.6	R	PDO_SQLITE	PDO	ext/pdo_sqlite/config.m4:110 PHP_ADD_EXTENSION_DEP, ext/pdo_sqlite/config.m4:13 AC_MSG_ERROR, ext/pdo_sqlite/pdo_sqlite.c:46 ZEND_MOD_REQUIRED
5.6	R	PDO_SQLITE	SQLITE3	ext/pdo_sqlite/config.m4:98 PHP_ADD_EXTENSION_DEP
5.6	R	REDIS	HASH	ext/redis/config.m4:147 PHP_ADD_EXTENSION_DEP
5.6	R	REDIS.IGBINARY	IGBINARY	ext/redis/config.m4:60 PHP_ADD_EXTENSION_DEP, ext/redis/redis.c:493 ZEND_MOD_REQUIRED
5.6	R	REDIS.SESSION	SESSION	ext/redis/redis.c:496 ZEND_MOD_REQUIRED
5.6	R	SIMPLEXML	LIBXML	ext/simplexml/config.m4:15 AC_MSG_ERROR, ext/simplexml/config.m4:26 PHP_ADD_EXTENSION_DEP
5.6	R	SOAP	LIBXML	ext/soap/config.m4:15 AC_MSG_ERROR
5.6	R	WDDX	LIBXML	ext/wddx/config.m4:58 PHP_ADD_EXTENSION_DEP
5.6	R	XML	LIBXML	ext/xml/config.m4:24 AC_MSG_ERROR, ext/xml/config.m4:29 PHP_ADD_EXTENSION_DEP
5.6	R	XMLREADER	LIBXML	ext/xmlreader/config.m4:16 AC_MSG_ERROR, ext/xmlreader/php_xmlreader.c:326 ZEND_MOD_REQUIRED
5.6	R	XMLRPC	LIBXML	ext/xmlrpc/config.m4:26 PHP_ADD_EXTENSION_DEP
5.6	R	XMLWRITER	LIBXML	ext/xmlwriter/config.m4:16 AC_MSG_ERROR
*	R	XSL	DOM	ext/xsl uses DOM
5.6	R	XSL	LIBXML	ext/xsl/config.m4:12 AC_MSG_ERROR, ext/xsl/config.m4:66 PHP_ADD_EXTENSION_DEP, ext/xsl/php_xsl.c:43 ZEND_MOD_REQUIRED
*	X	APACHE	EMBED	build/php.m4 PHP_SELECT_SAPI
*	X	EMBED	APACHE	build/php.m4 PHP_SELECT_SAPI
*	X	GMAGICK	IMAGICK	ext/gmagick/config.m4:7 AC_MSG_ERROR
*	X	IMAGICK	GMAGICK	ext/gmagick/config.m4:7 AC_MSG_ERROR, ext/imagick/imagick.c:1306 ZEND_MOD_CONFLICTS
*	D	CURL.BUNDLED	ossl3
*	D	CURL.SYSTEM	!ossl3
*	E	CTYPE
*	E	DOM
*	E	FILEINFO
*	E	FILTER
5.6	E	HASH
*	E	ICONV
5.6-7.4	E	JSON
*	E	LIBXML
*	E	PDO
*	E	PDO_SQLITE
*	E	PHAR
*	E	POSIX
*	E	SESSION
*	E	SIMPLEXML
*	E	SQLITE3
*	E	TOKENIZER
*	E	XML
*	E	XMLREADER
*	E	XMLWRITER
*	O	--datadir
5.6	O	--disable-ODBCRouter
5.6-8.4	O	--disable-adabas
*	O	--disable-apxs2
*	O	--disable-bcmath
5.6	O	--disable-birdstep
*	O	--disable-bz2
*	O	--disable-calendar
*	O	--disable-cdb
*	O	--disable-cgi
*	O	--disable-ctype
*	O	--disable-curl
*	O	--disable-custom-odbc
*	O	--disable-db1
*	O	--disable-db2
*	O	--disable-db3
*	O	--disable-db4
*	O	--disable-dba
*	O	--disable-dbm
5.6-8.4	O	--disable-dbmaker
*	O	--disable-debug
*	O	--disable-dom
*	O	--disable-embed
5.6	O	--disable-embedded-mysqli
5.6-8.4	O	--disable-empress
5.6-8.4	O	--disable-empress-bcs
*	O	--disable-enchant
5.6-8.4	O	--disable-esoob
*	O	--disable-exif
*	O	--disable-extension-loading
*	O	--disable-fileinfo
*	O	--disable-filter
*	O	--disable-flatfile
*	O	--disable-fpm
*	O	--disable-fpm-acl
*	O	--disable-fpm-group
*	O	--disable-fpm-systemd
*	O	--disable-fpm-user
5.6	O	--disable-freetype-dir
*	O	--disable-ftp
*	O	--disable-gd
*	O	--disable-gd-jis-conv
5.6	O	--disable-gd-native-ttf
*	O	--disable-gdbm
*	O	--disable-gearman
*	O	--disable-gettext
*	O	--disable-gmagick
*	O	--disable-gmp
5.6	O	--disable-hash
*	O	--disable-ibm-db2
*	O	--disable-iconv
5.6-7.4	O	--disable-iconv-dir
*	O	--disable-igbinary
*	O	--disable-imagick
5.6-8.3	O	--disable-imap
5.6-8.3	O	--disable-imap-ssl
*	O	--disable-inifile
5.6	O	--disable-interbase
*	O	--disable-intl
*	O	--disable-iodbc
*	O	--disable-ipv6
5.6	O	--disable-jpeg-dir
5.6-7.4	O	--disable-json
5.6-8.3	O	--disable-kerberos
*	O	--disable-ldap
*	O	--disable-ldap-sasl
*	O	--disable-libedit
5.6	O	--disable-libexpat-dir
*	O	--disable-liblzf
5.6	O	--disable-libmbfl
*	O	--disable-libmemcached-dir
*	O	--disable-libxml
5.6	O	--disable-libxml-dir
5.6	O	--disable-libzip
*	O	--disable-litespeed
5.6-7.4	O	--disable-maintainer-zts
*	O	--disable-mbregex
5.6	O	--disable-mbregex-backtrack
*	O	--disable-mbstring
*	O	--disable-mcrypt
*	O	--disable-memcache
*	O	--disable-memcache-session
*	O	--disable-memcached
*	O	--disable-memcached-igbinary
*	O	--disable-memcached-json
*	O	--disable-memcached-msgpack
*	O	--disable-memcached-protocol
*	O	--disable-memcached-sasl
*	O	--disable-memcached-session
*	O	--disable-mhash
*	O	--disable-mm
5.6	O	--disable-mssql
5.6	O	--disable-mysql
*	O	--disable-mysql-sock
*	O	--disable-mysqli
*	O	--disable-mysqlnd
*	O	--disable-mysqlnd-compression-support
*	O	--disable-ndbm
5.6-8.3	O	--disable-oci8
5.6-8.4	O	--disable-odbcver
5.6	O	--disable-onig
*	O	--disable-opcache-jit
*	O	--disable-opcache-static
*	O	--disable-openssl
*	O	--disable-openssl-dir
*	O	--disable-openssl-legacy-provider
*	O	--disable-pcntl
5.6	O	--disable-pcre-dir
5.6	O	--disable-pcre-regex
*	O	--disable-pdo
*	O	--disable-pdo-dblib
*	O	--disable-pdo-firebird
*	O	--disable-pdo-mysql
5.6-8.3	O	--disable-pdo-oci
*	O	--disable-pdo-odbc
*	O	--disable-pdo-pgsql
*	O	--disable-pdo-sqlite
*	O	--disable-pgsql
*	O	--disable-phar
*	O	--disable-phpdbg
*	O	--disable-phpdbg-debug
5.6	O	--disable-png-dir
*	O	--disable-posix
5.6-8.3	O	--disable-pspell
*	O	--disable-qdbm
*	O	--disable-readline
5.6	O	--disable-recode
*	O	--disable-redis
*	O	--disable-redis-igbinary
*	O	--disable-redis-lzf
*	O	--disable-redis-session
5.6	O	--disable-regex
5.6-8.4	O	--disable-sapdb
*	O	--disable-session
*	O	--disable-shmop
*	O	--disable-simplexml
*	O	--disable-snmp
*	O	--disable-soap
*	O	--disable-sockets
5.6-8.4	O	--disable-solid
*	O	--disable-sqlite3
*	O	--disable-ssh2
5.6	O	--disable-sybase-ct
*	O	--disable-system-ciphers
*	O	--disable-sysvmsg
*	O	--disable-sysvsem
*	O	--disable-sysvshm
5.6	O	--disable-t1lib
*	O	--disable-tcadb
*	O	--disable-tidy
*	O	--disable-tokenizer
*	O	--disable-unixODBC
5.6	O	--disable-vpx-dir
5.6	O	--disable-wddx
*	O	--disable-xml
*	O	--disable-xmlreader
5.6-7.4	O	--disable-xmlrpc
*	O	--disable-xmlwriter
5.6	O	--disable-xpm-dir
*	O	--disable-xsl
5.6	O	--disable-zend-signals
*	O	--disable-zip
*	O	--disable-zlib
*	O	--disable-zlib-dir
*	O	--disable-zts
5.6	O	--enable-ODBCRouter
5.6-8.4	O	--enable-adabas
*	O	--enable-apxs2
*	O	--enable-bcmath
5.6	O	--enable-birdstep
*	O	--enable-bz2
*	O	--enable-calendar
*	O	--enable-cdb
*	O	--enable-cgi
*	O	--enable-ctype
*	O	--enable-curl
*	O	--enable-custom-odbc
*	O	--enable-db1
*	O	--enable-db2
*	O	--enable-db3
*	O	--enable-db4
*	O	--enable-dba
*	O	--enable-dbm
5.6-8.4	O	--enable-dbmaker
*	O	--enable-debug
*	O	--enable-dom
*	O	--enable-dtrace
*	O	--enable-embed
5.6	O	--enable-embedded-mysqli
5.6-8.4	O	--enable-empress
5.6-8.4	O	--enable-empress-bcs
*	O	--enable-enchant
5.6-8.4	O	--enable-esoob
*	O	--enable-exif
*	O	--enable-extension-loading
*	O	--enable-fileinfo
*	O	--enable-filter
*	O	--enable-flatfile
*	O	--enable-fpm
*	O	--enable-fpm-acl
*	O	--enable-fpm-group
*	O	--enable-fpm-systemd
*	O	--enable-fpm-user
5.6	O	--enable-freetype-dir
*	O	--enable-ftp
*	O	--enable-gd
*	O	--enable-gd-jis-conv
5.6	O	--enable-gd-native-ttf
*	O	--enable-gdbm
*	O	--enable-gearman
*	O	--enable-gettext
*	O	--enable-gmagick
*	O	--enable-gmp
5.6	O	--enable-hash
*	O	--enable-ibm-db2
*	O	--enable-iconv
5.6-7.4	O	--enable-iconv-dir
*	O	--enable-igbinary
*	O	--enable-imagick
5.6-8.3	O	--enable-imap
5.6-8.3	O	--enable-imap-ssl
*	O	--enable-inifile
5.6	O	--enable-interbase
*	O	--enable-intl
*	O	--enable-iodbc
*	O	--enable-ipv6
5.6	O	--enable-jpeg-dir
5.6-7.4	O	--enable-json
5.6-8.3	O	--enable-kerberos
*	O	--enable-ldap
*	O	--enable-ldap-sasl
*	O	--enable-libedit
5.6	O	--enable-libexpat-dir
*	O	--enable-liblzf
5.6	O	--enable-libmbfl
*	O	--enable-libmemcached-dir
*	O	--enable-libxml
5.6	O	--enable-libxml-dir
5.6	O	--enable-libzip
*	O	--enable-litespeed
*	O	--enable-maintainer-zts
*	O	--enable-mbregex
5.6	O	--enable-mbregex-backtrack
*	O	--enable-mbstring
*	O	--enable-mcrypt
*	O	--enable-memcache
*	O	--enable-memcache-session
*	O	--enable-memcached
*	O	--enable-memcached-igbinary
*	O	--enable-memcached-json
*	O	--enable-memcached-msgpack
*	O	--enable-memcached-protocol
*	O	--enable-memcached-sasl
*	O	--enable-memcached-session
*	O	--enable-mhash
*	O	--enable-mm
5.6	O	--enable-mssql
5.6	O	--enable-mysql
*	O	--enable-mysql-sock
*	O	--enable-mysqli
*	O	--enable-mysqlnd
*	O	--enable-mysqlnd-compression-support
*	O	--enable-ndbm
5.6-8.3	O	--enable-oci8
5.6-8.4	O	--enable-odbcver
5.6	O	--enable-onig
*	O	--enable-opcache-jit
*	O	--enable-opcache-static
*	O	--enable-openssl
*	O	--enable-openssl-dir
*	O	--enable-openssl-legacy-provider
*	O	--enable-pcntl
5.6	O	--enable-pcre-dir
5.6	O	--enable-pcre-regex
*	O	--enable-pdo
*	O	--enable-pdo-dblib
*	O	--enable-pdo-firebird
*	O	--enable-pdo-mysql
5.6-8.3	O	--enable-pdo-oci
*	O	--enable-pdo-odbc
*	O	--enable-pdo-pgsql
*	O	--enable-pdo-sqlite
*	O	--enable-pgsql
*	O	--enable-phar
*	O	--enable-phpdbg
*	O	--enable-phpdbg-debug
5.6	O	--enable-png-dir
*	O	--enable-posix
5.6-8.3	O	--enable-pspell
*	O	--enable-qdbm
*	O	--enable-readline
5.6	O	--enable-recode
*	O	--enable-redis
*	O	--enable-redis-igbinary
*	O	--enable-redis-lzf
*	O	--enable-redis-session
5.6	O	--enable-regex
5.6-8.4	O	--enable-sapdb
*	O	--enable-session
*	O	--enable-shmop
*	O	--enable-simplexml
*	O	--enable-snmp
*	O	--enable-soap
*	O	--enable-sockets
5.6-8.4	O	--enable-solid
*	O	--enable-sqlite3
*	O	--enable-ssh2
5.6	O	--enable-sybase-ct
*	O	--enable-system-ciphers
*	O	--enable-sysvmsg
*	O	--enable-sysvsem
*	O	--enable-sysvshm
5.6	O	--enable-t1lib
*	O	--enable-tcadb
*	O	--enable-tidy
*	O	--enable-tokenizer
*	O	--enable-unixODBC
5.6	O	--enable-vpx-dir
5.6	O	--enable-wddx
*	O	--enable-xml
*	O	--enable-xmlreader
5.6-7.4	O	--enable-xmlrpc
*	O	--enable-xmlwriter
5.6	O	--enable-xpm-dir
*	O	--enable-xsl
5.6	O	--enable-zend-signals
*	O	--enable-zip
*	O	--enable-zlib
*	O	--enable-zlib-dir
*	O	--enable-zts
*	O	--includedir
*	O	--infodir
*	O	--libdir
*	O	--localstatedir
*	O	--mandir
*	O	--prefix
*	O	--program-suffix
*	O	--sysconfdir
5.6	O	--with-ODBCRouter
5.6-8.4	O	--with-adabas
*	O	--with-apxs2
*	O	--with-bcmath
5.6	O	--with-birdstep
*	O	--with-bz2
*	O	--with-calendar
*	O	--with-cdb
*	O	--with-cgi
*	O	--with-ctype
*	O	--with-curl
*	O	--with-custom-odbc
*	O	--with-db1
*	O	--with-db2
*	O	--with-db3
*	O	--with-db4
*	O	--with-dba
*	O	--with-dbm
5.6-8.4	O	--with-dbmaker
*	O	--with-dom
*	O	--with-embed
5.6	O	--with-embedded-mysqli
5.6-8.4	O	--with-empress
5.6-8.4	O	--with-empress-bcs
*	O	--with-enchant
5.6-8.4	O	--with-esoob
*	O	--with-exif
*	O	--with-external-pcre
*	O	--with-fileinfo
*	O	--with-filter
*	O	--with-flatfile
*	O	--with-fpm
*	O	--with-fpm-group
*	O	--with-fpm-systemd
*	O	--with-fpm-user
5.6	O	--with-freetype-dir
*	O	--with-ftp
*	O	--with-gd
*	O	--with-gd-jis-conv
5.6	O	--with-gd-native-ttf
*	O	--with-gdbm
*	O	--with-gearman
*	O	--with-gettext
*	O	--with-gmagick
*	O	--with-gmp
5.6	O	--with-hash
*	O	--with-ibm-db2
*	O	--with-iconv
5.6	O	--with-icu-dir
*	O	--with-igbinary
*	O	--with-imagick
5.6-8.3	O	--with-imap
5.6-8.3	O	--with-imap-ssl
*	O	--with-inifile
5.6	O	--with-interbase
*	O	--with-intl
*	O	--with-iodbc
5.6	O	--with-jpeg-dir
5.6-7.4	O	--with-json
5.6-8.3	O	--with-kerberos
*	O	--with-ldap
*	O	--with-ldap-sasl
*	O	--with-libedit
5.6	O	--with-libexpat-dir
*	O	--with-liblzf
5.6	O	--with-libmbfl
*	O	--with-libmemcached-dir
*	O	--with-libxml
*	O	--with-libxml-dir
*	O	--with-litespeed
5.6-7.4	O	--with-maintainer-zts
*	O	--with-mbregex
5.6	O	--with-mbregex-backtrack
*	O	--with-mbstring
*	O	--with-mcrypt
*	O	--with-memcache
*	O	--with-memcache-session
*	O	--with-memcached
*	O	--with-memcached-igbinary
*	O	--with-memcached-json
*	O	--with-memcached-msgpack
*	O	--with-memcached-protocol
*	O	--with-memcached-sasl
*	O	--with-memcached-session
*	O	--with-mhash
*	O	--with-mm
5.6	O	--with-mssql
5.6	O	--with-mysql
*	O	--with-mysql-sock
*	O	--with-mysqli
*	O	--with-mysqlnd
*	O	--with-mysqlnd-compression-support
*	O	--with-ndbm
5.6-8.3	O	--with-oci8
5.6-8.4	O	--with-odbcver
5.6	O	--with-onig
5.6-8.4	O	--with-opcache
5.6-8.4	O	--with-opcache-static
*	O	--with-openssl
*	O	--with-openssl-argon2
*	O	--with-openssl-legacy-provider
*	O	--with-password-argon2
*	O	--with-pcntl
*	O	--with-pcre-jit
*	O	--with-pcre-regex
*	O	--with-pdo
*	O	--with-pdo-dblib
*	O	--with-pdo-firebird
*	O	--with-pdo-mysql
5.6-8.3	O	--with-pdo-oci
*	O	--with-pdo-odbc
*	O	--with-pdo-pgsql
*	O	--with-pdo-sqlite
*	O	--with-pgsql
*	O	--with-phar
*	O	--with-phpdbg
*	O	--with-phpdbg-debug
5.6	O	--with-png-dir
*	O	--with-posix
5.6-8.3	O	--with-pspell
*	O	--with-qdbm
*	O	--with-readline
5.6	O	--with-recode
*	O	--with-redis
*	O	--with-redis-igbinary
*	O	--with-redis-lzf
*	O	--with-redis-session
5.6	O	--with-regex
5.6-8.4	O	--with-sapdb
*	O	--with-session
*	O	--with-shmop
*	O	--with-simplexml
*	O	--with-snmp
*	O	--with-soap
*	O	--with-sockets
5.6-8.4	O	--with-solid
*	O	--with-sqlite3
*	O	--with-ssh2
5.6	O	--with-sybase-ct
*	O	--with-system-ciphers
*	O	--with-sysvmsg
*	O	--with-sysvsem
*	O	--with-sysvshm
5.6	O	--with-t1lib
*	O	--with-tcadb
*	O	--with-tidy
*	O	--with-tokenizer
*	O	--with-unixODBC
5.6	O	--with-vpx-dir
5.6	O	--with-wddx
*	O	--with-xml
*	O	--with-xmlreader
5.6-7.4	O	--with-xmlrpc
*	O	--with-xmlwriter
5.6	O	--with-xpm-dir
*	O	--with-xsl
*	O	--with-zip
*	O	--with-zlib
5.6	O	--without-ODBCRouter
5.6-8.4	O	--without-adabas
*	O	--without-apxs2
*	O	--without-bcmath
5.6	O	--without-birdstep
*	O	--without-bz2
*	O	--without-calendar
*	O	--without-cdb
*	O	--without-cgi
*	O	--without-ctype
*	O	--without-curl
*	O	--without-custom-odbc
*	O	--without-db1
*	O	--without-db2
*	O	--without-db3
*	O	--without-db4
*	O	--without-dba
*	O	--without-dbm
5.6-8.4	O	--without-dbmaker
*	O	--without-dom
*	O	--without-embed
5.6	O	--without-embedded-mysqli
5.6-8.4	O	--without-empress
5.6-8.4	O	--without-empress-bcs
*	O	--without-enchant
5.6-8.4	O	--without-esoob
*	O	--without-exif
*	O	--without-fileinfo
*	O	--without-filter
*	O	--without-flatfile
*	O	--without-fpm
*	O	--without-fpm-acl
*	O	--without-fpm-group
*	O	--without-fpm-systemd
*	O	--without-fpm-user
5.6	O	--without-freetype-dir
*	O	--without-ftp
*	O	--without-gd
*	O	--without-gd-jis-conv
5.6	O	--without-gd-native-ttf
*	O	--without-gdbm
*	O	--without-gearman
*	O	--without-gettext
*	O	--without-gmagick
*	O	--without-gmp
5.6	O	--without-hash
*	O	--without-ibm-db2
*	O	--without-iconv
5.6-7.4	O	--without-iconv-dir
*	O	--without-igbinary
*	O	--without-imagick
5.6-8.3	O	--without-imap
5.6-8.3	O	--without-imap-ssl
*	O	--without-inifile
5.6	O	--without-interbase
*	O	--without-intl
*	O	--without-iodbc
5.6	O	--without-jpeg-dir
5.6-7.4	O	--without-json
5.6-8.3	O	--without-kerberos
*	O	--without-ldap
*	O	--without-ldap-sasl
*	O	--without-libedit
5.6	O	--without-libexpat-dir
*	O	--without-liblzf
5.6	O	--without-libmbfl
*	O	--without-libmemcached-dir
*	O	--without-libxml
5.6	O	--without-libxml-dir
5.6	O	--without-libzip
*	O	--without-litespeed
5.6-7.4	O	--without-maintainer-zts
*	O	--without-mbregex
5.6	O	--without-mbregex-backtrack
*	O	--without-mbstring
*	O	--without-mcrypt
*	O	--without-memcache
*	O	--without-memcache-session
*	O	--without-memcached
*	O	--without-memcached-igbinary
*	O	--without-memcached-json
*	O	--without-memcached-msgpack
*	O	--without-memcached-protocol
*	O	--without-memcached-sasl
*	O	--without-memcached-session
*	O	--without-mhash
*	O	--without-mm
5.6	O	--without-mssql
5.6	O	--without-mysql
*	O	--without-mysql-sock
*	O	--without-mysqli
*	O	--without-mysqlnd
*	O	--without-mysqlnd-compression-support
*	O	--without-ndbm
5.6-8.3	O	--without-oci8
5.6-8.4	O	--without-odbcver
5.6	O	--without-onig
5.6-8.4	O	--without-opcache
5.6-8.4	O	--without-opcache-static
*	O	--without-openssl
*	O	--without-openssl-dir
*	O	--without-openssl-legacy-provider
*	O	--without-pcntl
5.6	O	--without-pcre-dir
5.6	O	--without-pcre-regex
*	O	--without-pdo
*	O	--without-pdo-dblib
*	O	--without-pdo-firebird
*	O	--without-pdo-mysql
5.6-8.3	O	--without-pdo-oci
*	O	--without-pdo-odbc
*	O	--without-pdo-pgsql
*	O	--without-pdo-sqlite
*	O	--without-pgsql
*	O	--without-phar
*	O	--without-phpdbg
*	O	--without-phpdbg-debug
5.6	O	--without-png-dir
*	O	--without-posix
5.6-8.3	O	--without-pspell
*	O	--without-qdbm
*	O	--without-readline
5.6	O	--without-recode
*	O	--without-redis
*	O	--without-redis-igbinary
*	O	--without-redis-lzf
*	O	--without-redis-session
5.6	O	--without-regex
5.6-8.4	O	--without-sapdb
*	O	--without-session
*	O	--without-shmop
*	O	--without-simplexml
*	O	--without-snmp
*	O	--without-soap
*	O	--without-sockets
5.6-8.4	O	--without-solid
*	O	--without-sqlite3
*	O	--without-ssh2
5.6	O	--without-sybase-ct
*	O	--without-system-ciphers
*	O	--without-sysvmsg
*	O	--without-sysvsem
*	O	--without-sysvshm
5.6	O	--without-t1lib
*	O	--without-tcadb
*	O	--without-tidy
*	O	--without-tokenizer
*	O	--without-unixODBC
5.6	O	--without-vpx-dir
5.6	O	--without-wddx
*	O	--without-xml
*	O	--without-xmlreader
5.6-7.4	O	--without-xmlrpc
*	O	--without-xmlwriter
5.6	O	--without-xpm-dir
*	O	--without-xsl
*	O	--without-zip
*	O	--without-zlib
*	O	--without-zlib-dir
5.6-8.4	N	OPCACHE_STATIC
*	N	NODL
5.6	N	ZSIGNALS
*	V	PREFIX	/usr/local	-	Install directory	--prefix=%V --program-suffix=%S --sysconfdir=%V/etc/php%S --libdir=%V/lib/php%S --includedir=%V/include/php%S --datadir=%V/share/php%S --mandir=%V/share/man	as the ports, the version at the end of the names: bin/php%S, sbin/php-fpm%S, etc/php%S (php.ini with --with-layout=GNU, php-fpm.conf), lib/php%S, include/php%S, share/php%S
5.6	V	MYSQL_SOCK	/tmp/mysql.sock	MYSQL	MySQL socket	--with-mysql-sock=%V	default of mysql/mysqli/pdo_mysql.default_socket; 5.6 takes it only with the mysql extension; empty: none (mysqlnd uses /tmp/mysql.sock)
7.4+	S	017	swoole	check	SWOOLE	-	Swoole options
7.4+	S	013	openswoole	check	OPENSWOOLE	-	OpenSwoole options
7.4+	I	core	005	PHPDBG	0	--enable-phpdbg	--disable-phpdbg	Interactive PHP debugger	bin/phpdbg; PHP builds it by default, also with --disable-all (configure reads the SAPIs first)
7.4	I	core	007	ZTS	0	--enable-maintainer-zts	-	Force Zend Thread Safety (ZTS) build	for Apache with the event or worker MPM; slower
7.4+	I	core	016	PCRE	0	--with-external-pcre=/usr/local	-	Use system pcre instead of bundled one	the bundled PCRE2 10.49 is newer than the package pcre2: not needed
7.4	I	ext	000	ARGON2	0	--with-password-argon2=/usr/local	-	Argon2 in password_hash()	package libargon2
7.4+	I	ext	009	EXCIMER	0	--enable-excimer	-	Excimer sampling profiler (PECL)	-
7.4+	I	ext	011	FFI	0	--with-ffi	-	Foreign Function Interface support	package libffi
7.4+	I	ext	015	GD	0	--enable-gd --with-external-gd	-	GD library support	package libgd, its formats
7.4+	I	ext	026	INTL	0	--enable-intl	-	Internationalization(ICU)	package icu
7.4+	I	ext	029	LIBXML	0	--with-libxml	-	libxml2 support (needed by the XML extensions)	package libxml2
7.4+	I	ext	030	MBSTRING	0	--enable-mbstring	-	multibyte string support	mb_ereg_* need the package oniguruma: next screen
7.4+	I	ext	031	MCRYPT	0	--with-mcrypt=/usr/local	-	Encryption support	PECL mcrypt of azsupport/ports; package libmcrypt
7.4+	I	ext	036	MYSQLI	0	--with-mysqli=mysqlnd	-	MySQLi database support	on mysqlnd: no MySQL client needed
7.4+	I	ext	038	OPENSSL	0	--with-openssl	-	OpenSSL support	OpenSSL of the base system
7.4+	I	ext	039	OPENSWOOLE	0	--enable-openswoole	-	OpenSwoole: coroutines, asynchronous servers (PECL)	heavy: only for applications on OpenSwoole; not with swoole
7.4+	I	pdo	044	PDO_MYSQL	0	--with-pdo-mysql=mysqlnd	-	PDO MySQL driver	on mysqlnd: no MySQL client needed
7.4+	I	pdo	046	PDO_PGSQL	0	--with-pdo-pgsql	-	PDO PostgreSQL driver	PostgreSQL client package (postgresqlNN-client)
7.4+	I	pdo	047	PDO_SQLITE	0	--with-pdo-sqlite	-	PDO sqlite driver	package sqlite3
7.4+	I	ext	048	PGSQL	0	--with-pgsql	-	PostgreSQL database support	PostgreSQL client package (postgresqlNN-client)
7.4+	I	ext	061	SODIUM	0	--with-sodium	-	Sodium encryption support	package libsodium
7.4+	I	ext	062	SQLITE3	0	--with-sqlite3	-	sqlite3 support	package sqlite3
7.4+	I	ext	064	SWOOLE	0	--enable-swoole	-	Swoole: coroutines, asynchronous servers (PECL)	heavy: only for applications on Swoole; not with openswoole
7.4+	I	ext	076	XSL	0	--with-xsl	-	XSL support (Implies DOM)	package libxslt
7.4+	I	ext	077	ZIP	0	--with-zip	-	ZIP support	package libzip
7.4+	I	ext	078	ZLIB	0	--with-zlib	-	ZLIB support	zlib of the base system
7.4+	I	mbstring	000	MBSTRING.REGEX	1	-	--disable-mbregex	Enable multibyte regex support	mb_ereg_*; needs the package oniguruma
7.4+	I	dba	007	DBA.LMDB	0	--with-lmdb=/usr/local	-	LMDB database support	package lmdb
7.4	I	redis	001	REDIS.JSON	1	-	--disable-redis-json	JSON serializer	needs the json extension
7.4+	I	redis	003	REDIS.LZ4	0	--enable-redis-lz4 --with-liblz4	-	Build with lz4 support	package liblz4
7.4+	I	redis	004	REDIS.ZSTD	1	--enable-redis-zstd	-	Build with zstd support	package zstd
7.4+	I	swoole	000	SWOOLE.CURL	0	--enable-swoole-curl	-	Coroutine curl hook	needs the curl extension
7.4+	I	swoole	001	SWOOLE.BROTLI	0	--enable-brotli	--disable-brotli	Brotli compression	package brotli
7.4+	I	openswoole	000	OPENSWOOLE.HTTP2	0	--enable-http2	-	HTTP/2 server	-
7.4+	I	openswoole	001	OPENSWOOLE.CARES	0	--enable-cares	-	c-ares asynchronous DNS	package c-ares
7.4+	I	openswoole	002	OPENSWOOLE.POSTGRES	0	--with-postgres	-	Coroutine PostgreSQL client	PostgreSQL client package
7.4-8.3	R	DOM	LIBXML	ext/dom/config.m4:10 AC_MSG_ERROR, ext/dom/config.m4:28 PHP_ADD_EXTENSION_DEP
7.4+	R	MEMCACHE.SESSION	SESSION	ext/memcache/config9.m4:127 PHP_ADD_EXTENSION_DEP
7.4+	R	MEMCACHED.IGBINARY	IGBINARY	ext/memcached/config.m4:211 PHP_ADD_EXTENSION_DEP, ext/memcached/php_memcached.c:4055 ZEND_MOD_REQUIRED
7.4+	R	MEMCACHED.SESSION	SESSION	ext/memcached/config.m4:197 PHP_ADD_EXTENSION_DEP, ext/memcached/php_memcached.c:4052 ZEND_MOD_REQUIRED
7.4	R	PDO_DBLIB	PDO	ext/pdo_dblib/config.m4:64 PHP_ADD_EXTENSION_DEP, ext/pdo_dblib/config.m4:9 AC_MSG_ERROR, ext/pdo_dblib/pdo_dblib.c:41 ZEND_MOD_REQUIRED
7.4	R	PDO_FIREBIRD	PDO	ext/pdo_firebird/config.m4:10 AC_MSG_ERROR, ext/pdo_firebird/config.m4:66 PHP_ADD_EXTENSION_DEP, ext/pdo_firebird/pdo_firebird.c:39 ZEND_MOD_REQUIRED
7.4	R	PDO_MYSQL	PDO	ext/pdo_mysql/config.m4:131 PHP_ADD_EXTENSION_DEP, ext/pdo_mysql/config.m4:31 AC_MSG_ERROR, ext/pdo_mysql/pdo_mysql.c:234 ZEND_MOD_REQUIRED
7.4	R	PDO_ODBC	PDO	ext/pdo_odbc/config.m4:143 PHP_ADD_EXTENSION_DEP, ext/pdo_odbc/config.m4:29 AC_MSG_ERROR, ext/pdo_odbc/pdo_odbc.c:39 ZEND_MOD_REQUIRED
7.4	R	PDO_PGSQL	PDO	ext/pdo_pgsql/config.m4:10 AC_MSG_ERROR, ext/pdo_pgsql/config.m4:89 PHP_ADD_EXTENSION_DEP, ext/pdo_pgsql/pdo_pgsql.c:45 ZEND_MOD_REQUIRED
7.4	R	PDO_SQLITE	PDO	ext/pdo_sqlite/config.m4:10 AC_MSG_ERROR, ext/pdo_sqlite/config.m4:33 PHP_ADD_EXTENSION_DEP, ext/pdo_sqlite/pdo_sqlite.c:41 ZEND_MOD_REQUIRED
7.4+	R	REDIS.IGBINARY	IGBINARY	ext/redis/config.m4:139 PHP_ADD_EXTENSION_DEP, ext/redis/redis.c:125 ZEND_MOD_REQUIRED
7.4	R	REDIS.JSON	JSON	ext/redis/config.m4:98 PHP_ADD_EXTENSION_DEP, ext/redis/redis.c:131 ZEND_MOD_REQUIRED
7.4+	R	REDIS.SESSION	SESSION	ext/redis/redis.c:134 ZEND_MOD_REQUIRED
7.4-8.3	R	SIMPLEXML	LIBXML	ext/simplexml/config.m4:10 AC_MSG_ERROR, ext/simplexml/config.m4:19 PHP_ADD_EXTENSION_DEP
7.4-8.3	R	SOAP	LIBXML	ext/soap/config.m4:9 AC_MSG_ERROR
7.4+	R	SWOOLE.CURL	CURL	hooks the curl extension
7.4-8.3	R	XML	LIBXML	ext/xml/config.m4:22 AC_MSG_ERROR, ext/xml/config.m4:27 PHP_ADD_EXTENSION_DEP
7.4	R	XMLREADER	LIBXML	ext/xmlreader/config.m4:10 AC_MSG_ERROR, ext/xmlreader/php_xmlreader.c:324 ZEND_MOD_REQUIRED
7.4	R	XMLRPC	LIBXML	ext/xmlrpc/config.m4:22 PHP_ADD_EXTENSION_DEP
7.4-8.3	R	XMLWRITER	LIBXML	ext/xmlwriter/config.m4:10 AC_MSG_ERROR
7.4	R	XSL	LIBXML	ext/xsl/config.m4:31 PHP_ADD_EXTENSION_DEP, ext/xsl/config.m4:9 AC_MSG_ERROR, ext/xsl/php_xsl.c:41 ZEND_MOD_REQUIRED
7.4+	X	OPENSWOOLE	SWOOLE	ext/openswoole/config.m4:52 AC_MSG_ERROR
7.4+	X	SWOOLE	OPENSWOOLE	ext/openswoole/config.m4:52 AC_MSG_ERROR
7.4+	O	--disable-asan
7.4+	O	--disable-brotli
7.4+	O	--disable-brotli-dir
7.4+	O	--disable-cares
7.4+	O	--disable-debug-log
7.4+	O	--disable-excimer
7.4+	O	--disable-expat
7.4+	O	--disable-external-gd
7.4+	O	--disable-external-pcre
7.4+	O	--disable-ffi
7.4+	O	--disable-freetype
7.4+	O	--disable-http2
7.4+	O	--disable-huge-code-pages
7.4+	O	--disable-jemalloc-dir
7.4+	O	--disable-jpeg
7.4+	O	--disable-liblz4
7.4+	O	--disable-libzstd
7.4+	O	--disable-lmdb
7.4+	O	--disable-openswoole
7.4+	O	--disable-password-argon2
7.4+	O	--disable-pcre-jit
7.4+	O	--disable-phpdbg-readline
7.4	O	--disable-phpdbg-webhelper
7.4+	O	--disable-postgres
7.4+	O	--disable-redis-json
7.4+	O	--disable-redis-lz4
7.4+	O	--disable-redis-msgpack
7.4+	O	--disable-redis-zstd
7.4+	O	--disable-sodium
7.4+	O	--disable-swoole
7.4+	O	--disable-swoole-coverage
7.4+	O	--disable-swoole-curl
7.4+	O	--disable-swoole-dev
7.4+	O	--disable-swoole-json
7.4+	O	--disable-system-fastlz
7.4+	O	--disable-thread-context
7.4+	O	--disable-trace-log
7.4+	O	--disable-webp
7.4+	O	--disable-xpm
7.4+	O	--disable-zstd
7.4+	O	--enable-asan
7.4+	O	--enable-brotli
7.4+	O	--enable-brotli-dir
7.4+	O	--enable-cares
7.4+	O	--enable-debug-log
7.4+	O	--enable-excimer
7.4+	O	--enable-expat
7.4+	O	--enable-external-gd
7.4+	O	--enable-external-pcre
7.4+	O	--enable-ffi
7.4+	O	--enable-freetype
7.4+	O	--enable-http2
7.4+	O	--enable-huge-code-pages
7.4+	O	--enable-jemalloc-dir
7.4+	O	--enable-jpeg
7.4+	O	--enable-liblz4
7.4+	O	--enable-libzstd
7.4+	O	--enable-lmdb
7.4+	O	--enable-openswoole
7.4+	O	--enable-password-argon2
7.4+	O	--enable-pcre-jit
7.4+	O	--enable-phpdbg-readline
7.4	O	--enable-phpdbg-webhelper
7.4+	O	--enable-postgres
7.4+	O	--enable-redis-json
7.4+	O	--enable-redis-lz4
7.4+	O	--enable-redis-msgpack
7.4+	O	--enable-redis-zstd
7.4+	O	--enable-sodium
7.4+	O	--enable-swoole
7.4+	O	--enable-swoole-coverage
7.4+	O	--enable-swoole-curl
7.4+	O	--enable-swoole-dev
7.4+	O	--enable-swoole-json
7.4+	O	--enable-system-fastlz
7.4+	O	--enable-thread-context
7.4+	O	--enable-trace-log
7.4+	O	--enable-webp
7.4+	O	--enable-xpm
7.4+	O	--enable-zstd
7.4+	O	--with-asan
7.4+	O	--with-brotli
7.4+	O	--with-brotli-dir
7.4+	O	--with-cares
7.4+	O	--with-debug-log
7.4+	O	--with-excimer
7.4+	O	--with-expat
7.4+	O	--with-external-gd
7.4+	O	--with-ffi
7.4+	O	--with-freetype
7.4+	O	--with-http2
7.4+	O	--with-huge-code-pages
7.4+	O	--with-jemalloc-dir
7.4+	O	--with-jpeg
7.4+	O	--with-liblz4
7.4+	O	--with-libzstd
7.4+	O	--with-lmdb
7.4+	O	--with-openswoole
7.4+	O	--with-phpdbg-readline
7.4	O	--with-phpdbg-webhelper
7.4+	O	--with-postgres
7.4+	O	--with-redis-json
7.4+	O	--with-redis-lz4
7.4+	O	--with-redis-msgpack
7.4+	O	--with-redis-zstd
7.4+	O	--with-sodium
7.4+	O	--with-swoole
7.4+	O	--with-swoole-coverage
7.4+	O	--with-swoole-curl
7.4+	O	--with-swoole-dev
7.4+	O	--with-swoole-json
7.4+	O	--with-system-fastlz
7.4+	O	--with-thread-context
7.4+	O	--with-trace-log
7.4+	O	--with-webp
7.4+	O	--with-xpm
7.4+	O	--with-zstd
7.4+	O	--without-asan
7.4+	O	--without-brotli
7.4+	O	--without-brotli-dir
7.4+	O	--without-cares
7.4+	O	--without-debug-log
7.4+	O	--without-excimer
7.4+	O	--without-expat
7.4+	O	--without-external-gd
7.4+	O	--without-external-pcre
7.4+	O	--without-ffi
7.4+	O	--without-freetype
7.4+	O	--without-http2
7.4+	O	--without-huge-code-pages
7.4+	O	--without-jemalloc-dir
7.4+	O	--without-jpeg
7.4+	O	--without-liblz4
7.4+	O	--without-libzstd
7.4+	O	--without-lmdb
7.4+	O	--without-openswoole
7.4+	O	--without-password-argon2
7.4+	O	--without-pcre-jit
7.4+	O	--without-phpdbg-readline
7.4	O	--without-phpdbg-webhelper
7.4+	O	--without-postgres
7.4+	O	--without-redis-json
7.4+	O	--without-redis-lz4
7.4+	O	--without-redis-msgpack
7.4+	O	--without-redis-zstd
7.4+	O	--without-sodium
7.4+	O	--without-swoole
7.4+	O	--without-swoole-coverage
7.4+	O	--without-swoole-curl
7.4+	O	--without-swoole-dev
7.4+	O	--without-swoole-json
7.4+	O	--without-system-fastlz
7.4+	O	--without-thread-context
7.4+	O	--without-trace-log
7.4+	O	--without-webp
7.4+	O	--without-xpm
7.4+	O	--without-zstd
7.4+	T	roundcube	Roundcube webmail	php-fpm and CLI for Roundcube 1.6/1.7: MySQL (PDO), zip, gd, imagick; no LDAP
7.4+	U	roundcube	CLI	1
7.4+	U	roundcube	FPM	1
7.4+	U	roundcube	CTYPE	1
7.4+	U	roundcube	CURL	1
7.4+	U	roundcube	DOM	1
7.4+	U	roundcube	EXIF	1
7.4+	U	roundcube	FILEINFO	1
7.4+	U	roundcube	FILTER	1
7.4+	U	roundcube	GD	1
7.4+	U	roundcube	ICONV	1
7.4+	U	roundcube	IMAGICK	1
7.4+	U	roundcube	INTL	1
7.4	U	roundcube	JSON	1
7.4+	U	roundcube	LIBXML	1
7.4+	U	roundcube	MBSTRING	1
7.4+	U	roundcube	MBSTRING.REGEX	1
7.4+	U	roundcube	OPENSSL	1
7.4+	U	roundcube	PDO	1
7.4+	U	roundcube	PDO_MYSQL	1
7.4+	U	roundcube	SESSION	1
7.4+	U	roundcube	SOCKETS	1
7.4+	U	roundcube	XML	1
7.4+	U	roundcube	XMLWRITER	1
7.4+	U	roundcube	ZIP	1
7.4+	U	roundcube	APACHE	0
7.4+	U	roundcube	CGI	0
7.4+	U	roundcube	EMBED	0
7.4+	U	roundcube	PHPDBG	0
7.4+	U	roundcube	LDAP	0
7.4+	V	MYSQL_SOCK	/tmp/mysql.sock	MYSQLI PDO_MYSQL	MySQL socket	--with-mysql-sock=%V	default of mysqli.default_socket and pdo_mysql.default_socket; empty: none (mysqlnd uses /tmp/mysql.sock)
8.1+	I	core	007	ZTS	0	--enable-zts	-	Force Zend Thread Safety (ZTS) build	for Apache with the event or worker MPM; slower
8.1+	I	core	013	JIT	1	-	--disable-opcache-jit	OPcache JIT	compiled in by default; turned on in php.ini (opcache.jit, opcache.jit_buffer_size)
8.1-8.3	I	ext	000	ARGON2	0	--with-password-argon2	-	Argon2 in password_hash()	package libargon2
8.1+	I	swoole	003	SWOOLE.PGSQL	0	--enable-swoole-pgsql	-	Coroutine PostgreSQL client	PostgreSQL client package
8.1+	I	swoole	004	SWOOLE.SQLITE	0	--enable-swoole-sqlite	-	Coroutine SQLite (PDO)	package sqlite3
8.1+	I	swoole	005	SWOOLE.ODBC	0	--with-swoole-odbc=unixODBC,/usr/local	-	Coroutine ODBC (PDO)	package unixODBC
8.1-8.3	R	PDO_DBLIB	PDO	ext/pdo_dblib/config.m4:54 PHP_ADD_EXTENSION_DEP, ext/pdo_dblib/config.m4:9 AC_MSG_ERROR, ext/pdo_dblib/pdo_dblib.c:35 ZEND_MOD_REQUIRED
8.1-8.3	R	PDO_FIREBIRD	PDO	ext/pdo_firebird/config.m4:10 AC_MSG_ERROR, ext/pdo_firebird/config.m4:66 PHP_ADD_EXTENSION_DEP, ext/pdo_firebird/pdo_firebird.c:31 ZEND_MOD_REQUIRED
8.1-8.3	R	PDO_MYSQL	PDO	ext/pdo_mysql/config.m4:104 PHP_ADD_EXTENSION_DEP, ext/pdo_mysql/config.m4:31 AC_MSG_ERROR, ext/pdo_mysql/pdo_mysql.c:219 ZEND_MOD_REQUIRED
8.1-8.2	R	PDO_ODBC	PDO	ext/pdo_odbc/config.m4:143 PHP_ADD_EXTENSION_DEP, ext/pdo_odbc/config.m4:29 AC_MSG_ERROR, ext/pdo_odbc/pdo_odbc.c:31 ZEND_MOD_REQUIRED
8.1-8.3	R	PDO_PGSQL	PDO	ext/pdo_pgsql/config.m4:10 AC_MSG_ERROR, ext/pdo_pgsql/config.m4:82 PHP_ADD_EXTENSION_DEP, ext/pdo_pgsql/pdo_pgsql.c:31 ZEND_MOD_REQUIRED
8.1-8.3	R	PDO_SQLITE	PDO	ext/pdo_sqlite/config.m4:10 AC_MSG_ERROR, ext/pdo_sqlite/config.m4:33 PHP_ADD_EXTENSION_DEP, ext/pdo_sqlite/pdo_sqlite.c:32 ZEND_MOD_REQUIRED
8.1+	R	SWOOLE.ODBC	PDO	PDO driver
8.1+	R	SWOOLE.PGSQL	PDO	PDO driver
8.1+	R	SWOOLE.SQLITE	PDO	PDO driver
8.1	R	XMLREADER	LIBXML	ext/xmlreader/config.m4:10 AC_MSG_ERROR, ext/xmlreader/php_xmlreader.c:305 ZEND_MOD_REQUIRED
8.1-8.3	R	XSL	LIBXML	ext/xsl/config.m4:31 PHP_ADD_EXTENSION_DEP, ext/xsl/config.m4:9 AC_MSG_ERROR, ext/xsl/php_xsl.c:31 ZEND_MOD_REQUIRED
8.1-8.4	X	ZTS	OPCACHE_STATIC	before PHP 8.5 the JIT reaches thread data only from opcache.so
8.1+	O	--disable-avif
8.1+	O	--disable-external-libcrypt
8.1+	O	--disable-fpm-apparmor
8.1+	O	--disable-iouring
8.1+	O	--disable-nghttp2-dir
8.1+	O	--disable-swoole-coro-time
8.1+	O	--disable-swoole-odbc
8.1+	O	--disable-swoole-oracle
8.1+	O	--disable-swoole-pgsql
8.1+	O	--disable-swoole-sqlite
8.1	O	--disable-swoole-stdext
8.1+	O	--disable-swoole-thread
8.1+	O	--enable-avif
8.1+	O	--enable-external-libcrypt
8.1+	O	--enable-fpm-apparmor
8.1+	O	--enable-iouring
8.1+	O	--enable-nghttp2-dir
8.1+	O	--enable-swoole-coro-time
8.1+	O	--enable-swoole-odbc
8.1+	O	--enable-swoole-oracle
8.1+	O	--enable-swoole-pgsql
8.1+	O	--enable-swoole-sqlite
8.1	O	--enable-swoole-stdext
8.1+	O	--enable-swoole-thread
8.1+	O	--with-avif
8.1+	O	--with-external-libcrypt
8.1+	O	--with-fpm-apparmor
8.1+	O	--with-iouring
8.1+	O	--with-nghttp2-dir
8.1+	O	--with-opcache-jit
8.1+	O	--with-swoole-coro-time
8.1+	O	--with-swoole-odbc
8.1+	O	--with-swoole-oracle
8.1+	O	--with-swoole-pgsql
8.1+	O	--with-swoole-sqlite
8.1	O	--with-swoole-stdext
8.1+	O	--with-swoole-thread
8.1+	O	--with-zts
8.1+	O	--without-avif
8.1+	O	--without-external-libcrypt
8.1+	O	--without-fpm-apparmor
8.1+	O	--without-iouring
8.1+	O	--without-nghttp2-dir
8.1+	O	--without-opcache-jit
8.1+	O	--without-swoole-coro-time
8.1+	O	--without-swoole-odbc
8.1+	O	--without-swoole-oracle
8.1+	O	--without-swoole-pgsql
8.1+	O	--without-swoole-sqlite
8.1	O	--without-swoole-stdext
8.1+	O	--without-swoole-thread
8.1+	O	--without-zts
8.2+	I	swoole	006	SWOOLE.FIREBIRD	0	--with-swoole-firebird	-	Coroutine Firebird (PDO)	Firebird client package
8.2+	I	swoole	007	SWOOLE.SSH2	0	--with-swoole-ssh2	-	Enable SSH2 support	package libssh2
8.2+	R	SWOOLE.FIREBIRD	PDO	PDO driver
8.2	R	XMLREADER	LIBXML	ext/xmlreader/config.m4:10 AC_MSG_ERROR, ext/xmlreader/php_xmlreader.c:304 ZEND_MOD_REQUIRED
8.2+	O	--disable-fpm-selinux
8.2+	O	--disable-liburing-dir
8.2+	O	--disable-swoole-firebird
8.2+	O	--disable-swoole-ftp
8.2+	O	--disable-swoole-ssh2
8.2+	O	--disable-uring-socket
8.2+	O	--enable-fpm-selinux
8.2+	O	--enable-liburing-dir
8.2+	O	--enable-swoole-firebird
8.2+	O	--enable-swoole-ftp
8.2+	O	--enable-swoole-ssh2
8.2+	O	--enable-uring-socket
8.2+	O	--with-fpm-selinux
8.2+	O	--with-liburing-dir
8.2+	O	--with-swoole-firebird
8.2+	O	--with-swoole-ftp
8.2+	O	--with-swoole-ssh2
8.2+	O	--with-uring-socket
8.2+	O	--without-fpm-selinux
8.2+	O	--without-liburing-dir
8.2+	O	--without-swoole-firebird
8.2+	O	--without-swoole-ftp
8.2+	O	--without-swoole-ssh2
8.2+	O	--without-uring-socket
8.3	R	PDO_ODBC	PDO	ext/pdo_odbc/config.m4:143 PHP_ADD_EXTENSION_DEP, ext/pdo_odbc/config.m4:29 AC_MSG_ERROR, ext/pdo_odbc/pdo_odbc.c:32 ZEND_MOD_REQUIRED
8.3	R	XMLREADER	LIBXML	ext/xmlreader/config.m4:10 AC_MSG_ERROR, ext/xmlreader/php_xmlreader.c:306 ZEND_MOD_REQUIRED
8.3+	O	--disable-capstone
8.3+	O	--enable-capstone
8.3+	O	--with-capstone
8.3+	O	--without-capstone
8.4+	S	002	argon2	radio	ARGON2	-	Argon2: which implementation
8.4+	S	005	ftp	check	FTP	-	FTP options
8.4+	I	ext	000	ARGON2	0	-	-	Argon2 in password_hash()	libargon2 or OpenSSL 3.2: next screen
8.4+	I	argon2	000	ARGON2.LIBARGON2	1	--with-password-argon2	-	libargon2 (security/libargon2)	package libargon2; works with ZTS
8.4+	I	argon2	001	ARGON2.OPENSSL	0	--with-openssl-argon2	-	OpenSSL 3.2 and later (FreeBSD 15 base)	no libargon2; not with ZTS; adds openssl_password_hash(); as the ports on FreeBSD 15
8.4+	I	ftp	000	FTP.SSL	0	--with-ftp-ssl	-	FTP over SSL without the openssl extension	with OPENSSL on, ftp_ssl_connect is there anyway (ext/ftp/config.m4)
8.4+	R	ARGON2.OPENSSL	OPENSSL	it is part of the openssl extension
8.4	R	DOM	LIBXML	ext/dom/config.m4:261 PHP_ADD_EXTENSION_DEP
8.4+	R	PDO_DBLIB	PDO	ext/pdo_dblib/config.m4:44 PHP_ADD_EXTENSION_DEP, ext/pdo_dblib/pdo_dblib.c:38 ZEND_MOD_REQUIRED
8.4+	R	PDO_FIREBIRD	PDO	ext/pdo_firebird/config.m4:48 PHP_ADD_EXTENSION_DEP, ext/pdo_firebird/pdo_firebird.c:34 ZEND_MOD_REQUIRED
8.4	R	PDO_MYSQL	PDO	ext/pdo_mysql/config.m4:86 PHP_ADD_EXTENSION_DEP, ext/pdo_mysql/pdo_mysql.c:243 ZEND_MOD_REQUIRED
8.4+	R	PDO_ODBC	PDO	ext/pdo_odbc/config.m4:132 PHP_ADD_EXTENSION_DEP, ext/pdo_odbc/pdo_odbc.c:34 ZEND_MOD_REQUIRED
8.4+	R	PDO_PGSQL	PDO	ext/pdo_pgsql/config.m4:39 PHP_ADD_EXTENSION_DEP, ext/pdo_pgsql/pdo_pgsql.c:35 ZEND_MOD_REQUIRED
8.4+	R	PDO_SQLITE	PDO	ext/pdo_sqlite/config.m4:40 PHP_ADD_EXTENSION_DEP, ext/pdo_sqlite/pdo_sqlite.c:36 ZEND_MOD_REQUIRED
8.4+	R	SIMPLEXML	LIBXML	ext/simplexml/config.m4:12 PHP_ADD_EXTENSION_DEP
8.4	R	SOAP	LIBXML	ext/soap/config.m4:25 PHP_ADD_EXTENSION_DEP, ext/soap/soap.c:315 ZEND_MOD_REQUIRED
8.4+	R	XML	LIBXML	ext/xml/config.m4:26 PHP_ADD_EXTENSION_DEP
8.4	R	XMLREADER	LIBXML	ext/xmlreader/config.m4:13 PHP_ADD_EXTENSION_DEP, ext/xmlreader/php_xmlreader.c:352 ZEND_MOD_REQUIRED
8.4	R	XMLWRITER	LIBXML	ext/xmlwriter/config.m4:12 PHP_ADD_EXTENSION_DEP, ext/xmlwriter/php_xmlwriter.c:194 ZEND_MOD_REQUIRED
8.4+	R	XSL	LIBXML	ext/xsl/config.m4:24 PHP_ADD_EXTENSION_DEP, ext/xsl/php_xsl.c:30 ZEND_MOD_REQUIRED
8.4+	X	ZTS	ARGON2.OPENSSL	ext/openssl/config0.m4: "Not supported in ZTS mode for now"
8.4+	D	ARGON2.OPENSSL	ossl32
8.4+	D	ARGON2.LIBARGON2	!ossl32
8.4+	O	--disable-ftp-ssl
8.4+	O	--disable-mysqlnd-ssl
8.4+	O	--disable-openssl-argon2
8.4+	O	--enable-ftp-ssl
8.4+	O	--enable-mysqlnd-ssl
8.4+	O	--enable-openssl-argon2
8.4+	O	--with-ftp-ssl
8.4+	O	--with-mysqlnd-ssl
8.4+	O	--without-ftp-ssl
8.4+	O	--without-mysqlnd-ssl
8.4+	O	--without-openssl-argon2
8.5	R	DOM	LIBXML	ext/dom/config.m4:63 PHP_ADD_EXTENSION_DEP
8.5	R	PDO_MYSQL	PDO	ext/pdo_mysql/config.m4:86 PHP_ADD_EXTENSION_DEP, ext/pdo_mysql/pdo_mysql.c:246 ZEND_MOD_REQUIRED
8.5	R	SOAP	LIBXML	ext/soap/config.m4:25 PHP_ADD_EXTENSION_DEP, ext/soap/soap.c:322 ZEND_MOD_REQUIRED
8.5	R	XMLREADER	LIBXML	ext/xmlreader/config.m4:13 PHP_ADD_EXTENSION_DEP, ext/xmlreader/php_xmlreader.c:367 ZEND_MOD_REQUIRED
8.5	R	XMLWRITER	LIBXML	ext/xmlwriter/config.m4:12 PHP_ADD_EXTENSION_DEP, ext/xmlwriter/php_xmlwriter.c:182 ZEND_MOD_REQUIRED
8.5	O	--disable-external-uriparser
8.5	O	--enable-external-uriparser
8.5	O	--with-external-uriparser
8.5	O	--without-external-uriparser
EOF
}
# --- end of data ---

# --- arguments ----------------------------------------------------------------------
pkg_branch=""
if [ "${1:-}" = "--package" ]; then
    [ $# -eq 5 ] || die "--package <branch> <source tree> <stage> <configure script>"
    pkg_branch="$2" pkg_src="$3" pkg_stage="$4" pkg_cfg="$5"
    set --
fi
branch="" batch="" reset="" list="" changes="" values="" template="" build="" install="" repo=""
for a in "$@"; do
    case "$a" in
        -h|--help) echo "azbsd-ports.sh $AZBSD_PORTS_VERSION, $AZBSD_PORTS_SITES"; echo; sed -n '2,/^$/s/^# \{0,1\}//p' "$0"; exit 0 ;;
        --version) echo "azbsd-ports.sh $AZBSD_PORTS_VERSION, $AZBSD_PORTS_SITES"; exit 0 ;;
        --batch) batch=1 ;;
        --build) build=1 ;;
        --install) install=1 ;;
        --repo) repo=1 ;;
        --reset) reset=1 ;;
        --list) list=1 ;;
        --template=*) template="${a#--template=}" ;;
        [0-9].[0-9]) branch="$a" ;;
        [+-][A-Z]*) changes="$changes $a" ;;
        [A-Z]*=*) values="$values$a
" ;;
        *) die "unknown argument: $a (sh azbsd-ports.sh --help)" ;;
    esac
done
[ -z "$changes$values" ] || [ -n "$batch" ] || die "+ID, -ID and ID=value are for --batch"
[ -z "$build$install" ] || [ -n "$batch" ] || die "--build and --install are for --batch (the menu asks)"
[ -z "$install" ] || [ -n "$build" ] || die "--install needs --build"

# --- /usr/local/azbsd, its repository of pkg, and the builds of the packages ---
AZ="${AZBSD_PREFIX:-/usr/local/azbsd}"
# the static tree of azbsd (static archives, static/bin/pkg-config, the MagickWand-config
# of ImageMagick7, the OpenSSL of the port): what PHP built here is linked with; the shared
# libraries of pkg mode are the top tree $AZ/lib, $AZ/include, $AZ/bin
AZS="$AZ/static"
AZBSD_URL="${AZBSD_URL:-https://github.com/azsupport/php-src}"
# the repository azbsd of pkg: the releases of the tree of ports azsupport/ports (08.11.2026)
AZBSD_REPO_URL="${AZBSD_REPO_URL:-https://github.com/azsupport/ports}"
AZBSD_REPO_CONF="${AZBSD_REPO_CONF:-/usr/local/etc/pkg/repos/azbsd.conf}"
AZBSD_REPO_KEY="${AZBSD_REPO_KEY:-/usr/local/etc/pkg/keys/azbsd.pub}"
work="${AZBSD_PORTS_WORK:-/var/tmp/azbsd-ports}"
say() { echo "azbsd-ports: $*"; }
# the FreeBSD of this server (15.1) as pkg fills in ${VERSION_MAJOR}.${VERSION_MINOR} in the
# url of a repository, and as the releases of azsupport/ports name it: the version of the
# userland (freebsd-version -u; uname -r without it)
os_version() { _ov="$(freebsd-version -u 2>/dev/null || uname -r)"; echo "${_ov%%-*}"; }
# the x86-64 level of the repository azbsd for this CPU (cc -march=native; the packages are
# built for x86-64-v3 and -v2, and for x86-64-v4 on aZ's word only): x86-64-v3 with
# AVX2, BMI2, FMA, F16C, LZCNT and MOVBE, else x86-64-v2; x86-64-v4 with AVX512F,
# AVX512BW, AVX512CD, AVX512DQ and AVX512VL too, when its release is there (its
# meta.conf downloads), else x86-64-v3; cpu_level_why says it in words, and why.
# cpu_level_find asks once (call it outside $(...) first, so that the subshells of
# cpu_level take what it found)
cpu_level_v="" cpu_level_why=""
cpu_level_find() {
    [ -z "$cpu_level_v" ] || return 0
    if ! command -v cc > /dev/null 2>&1; then
        cpu_level_v=v2
        cpu_level_why="no cc (the compiler of the base system) to ask the CPU: x86-64-v2, which every x86-64 CPU runs"
        return 0
    fi
    _f="$(cc -march=native -dM -E - < /dev/null 2>/dev/null)"
    _m=""
    for _x in AVX2 BMI2 FMA F16C LZCNT MOVBE; do
        printf '%s\n' "$_f" | grep -q "^#define __${_x}__ 1" || _m="$_m $_x"
    done
    if [ -n "$_m" ]; then
        cpu_level_v=v2
        cpu_level_why="this CPU has not$_m (cc -march=native): the packages of x86-64-v2"
        return 0
    fi
    cpu_level_v=v3
    cpu_level_why="this CPU has AVX2, BMI2, FMA, F16C, LZCNT and MOVBE (cc -march=native): the packages of x86-64-v3"
    _m=""
    for _x in AVX512F AVX512BW AVX512CD AVX512DQ AVX512VL; do
        printf '%s\n' "$_f" | grep -q "^#define __${_x}__ 1" || _m="$_m $_x"
    done
    [ -z "$_m" ] || return 0
    _u="$AZBSD_REPO_URL/releases/download/azbsd$(os_version)-amd64v4${AZBSD_CANDIDATE:+-candidate}"
    if mkdir -p "$work" 2>/dev/null && fetch -q -o "$work/meta-v4.conf" "$_u/meta.conf" 2>/dev/null; then
        cpu_level_v=v4
        cpu_level_why="this CPU has AVX2, BMI2, FMA, F16C, LZCNT, MOVBE, AVX512F, AVX512BW, AVX512CD, AVX512DQ and AVX512VL (cc -march=native): the packages of x86-64-v4"
    else
        cpu_level_why="this CPU has AVX2, BMI2, FMA, F16C, LZCNT and MOVBE, and AVX-512 (cc -march=native), but no repository of x86-64-v4 is there ($_u/meta.conf does not download): the packages of x86-64-v3"
    fi
    rm -f "$work/meta-v4.conf"
}
cpu_level() { cpu_level_find; echo "$cpu_level_v"; }
# key_sha256 <file>: its SHA-256 (sha256 of FreeBSD, else sha256sum)
key_sha256() { sha256 -q "$1" 2>/dev/null || sha256sum "$1" 2>/dev/null | cut -d ' ' -f 1; }
# the url of the repository of the packages of /usr/local/azbsd for this FreeBSD and
# this CPU into repo_url_v: the files of the release azbsd<major>.<minor>-amd64v<level> of
# azsupport/ports (AZBSD_CANDIDATE=1: the candidate), the FreeBSD named by the variables of
# pkg, azbsd${VERSION_MAJOR}.${VERSION_MINOR}-amd64v<level> (since 14.12.2026; the README
# of azsupport/ports, "A server and the repository azbsd"): pkg fills them in with the
# FreeBSD of the server, so that after an upgrade of FreeBSD it reads the release of the new
# version. The release pkg reads here into repo_url_rel (azbsd15.1-amd64v3). The releases of
# the names before (azbsd-<major>-amd64v<level> of 13.12-14.12.2026, which stay as they were
# and are published no more; azsupport-fbsd<major>-amd64v<level>, -amd64-v<level> before
# 07.12.2026, with the packages of those names, azsupport in /usr/local/azsupport) are never
# taken here: until the release of this FreeBSD and level is there (its meta.conf does not
# download), repo_url_why says so and nothing is written. Like cpu_level_find: call it
# outside $(...) first
repo_url_v="" repo_url_why="" repo_url_rel=""
repo_url_find() {
    [ -z "$repo_url_v" ] || return 0
    _ru_l="$(cpu_level)${AZBSD_CANDIDATE:+-candidate}"
    repo_url_v="$AZBSD_REPO_URL/releases/download/azbsd\${VERSION_MAJOR}.\${VERSION_MINOR}-amd64$_ru_l"
    repo_url_rel="azbsd$(os_version)-amd64$_ru_l"
    fetch -q -o /dev/null "$AZBSD_REPO_URL/releases/download/$repo_url_rel/meta.conf" 2>/dev/null ||
        repo_url_why="$repo_url_rel, the release of FreeBSD $(os_version) for x86-64-$(cpu_level), is not there ($AZBSD_REPO_URL/releases/tag/$repo_url_rel has no meta.conf): nothing is written until it is published"
}
repo_url() { repo_url_find; echo "$repo_url_v"; }
# the repository azbsd of $AZBSD_REPO_CONF (repo_url), the line of the README of
# azsupport/ports; with the public key of the repository in $AZBSD_REPO_KEY pkg checks the
# signature of its catalog with it
repo_conf() {
    _rc_u="$(repo_url)"
    if [ -s "$AZBSD_REPO_KEY" ]; then
        printf 'azbsd: { url: "%s", signature_type: "pubkey", pubkey: "%s", priority: 100, enabled: yes }\n' "$_rc_u" "$AZBSD_REPO_KEY"
    else
        printf 'azbsd: { url: "%s", signature_type: "none", priority: 100, enabled: yes }\n' "$_rc_u"
    fi
}
# repo_rwhich: the line PKG_RWHICH_DATABASE = NO; into $AZBSD_PKG_CONF, as the README of
# azsupport/ports adds it with the repository: pkg 2.9 then does not fetch, at each update of
# the catalog of a repository, the list of all the files of its packages, nor compress it with
# zstd at level 19 (a minute or two for FreeBSD-ports); only pkg rwhich reads it. A line
# PKG_RWHICH_DATABASE there already stays as it is
AZBSD_PKG_CONF="${AZBSD_PKG_CONF:-/usr/local/etc/pkg.conf}"
repo_rwhich() {
    if grep -qs '^PKG_RWHICH_DATABASE' "$AZBSD_PKG_CONF"; then
        say "$AZBSD_PKG_CONF has $(grep '^PKG_RWHICH_DATABASE' "$AZBSD_PKG_CONF" | head -n 1): left as it is"
    elif echo 'PKG_RWHICH_DATABASE = NO;' >> "$AZBSD_PKG_CONF"; then
        say "$AZBSD_PKG_CONF: PKG_RWHICH_DATABASE = NO; added (pkg update fetches no list of the files of all the packages, which only pkg rwhich reads)"
    else
        say "cannot write $AZBSD_PKG_CONF: PKG_RWHICH_DATABASE = NO; not added"
    fi
}
# the repository azsupport, the name before 13.12.2026 of the repository azbsd: its file
# (azsupport.conf beside $AZBSD_REPO_CONF), with the key azsupport.pub, the same key
AZBSD_REPO_CONF_BEFORE="${AZBSD_REPO_CONF_BEFORE:-$(dirname "$AZBSD_REPO_CONF")/azsupport.conf}"
# repo_before_on: the repository azsupport of before 13.12.2026 is there and enabled
repo_before_on() { [ -f "$AZBSD_REPO_CONF_BEFORE" ] && grep -q 'enabled[[:space:]]*:[[:space:]]*yes' "$AZBSD_REPO_CONF_BEFORE"; }
# repo_before_off: azsupport.conf of before 13.12.2026 with enabled: no; the file stays, the way
# back is enabled: yes there, rm azbsd.conf and pkg update -f -r azsupport
repo_before_off() {
    repo_before_on || return 0
    if sed 's/enabled[[:space:]]*:[[:space:]]*yes/enabled: no/' "$AZBSD_REPO_CONF_BEFORE" > "$AZBSD_REPO_CONF_BEFORE.new" 2>/dev/null &&
        cat "$AZBSD_REPO_CONF_BEFORE.new" > "$AZBSD_REPO_CONF_BEFORE" 2>/dev/null; then
        rm -f "$AZBSD_REPO_CONF_BEFORE.new"
        say "$AZBSD_REPO_CONF_BEFORE, the repository azsupport of before 13.12.2026: enabled: no (the way back: enabled: yes there, rm $AZBSD_REPO_CONF, pkg update -f -r azsupport)"
        return 0
    fi
    rm -f "$AZBSD_REPO_CONF_BEFORE.new" 2>/dev/null
    say "cannot write $AZBSD_REPO_CONF_BEFORE: the repository azsupport of before 13.12.2026 is still enabled"
    return 1
}
# repo_migrate: a server of the repository azsupport of before 13.12.2026 (azsupport.conf,
# enabled, with the url of the release azsupport-fbsd<major>-amd64v<N>, or -amd64-v<N> of
# before 07.12.2026, or their -candidate) moves to azbsd once the release of its FreeBSD and
# level, azbsd<major>.<minor>-amd64v<N>, is there (the README of azsupport/ports, "A server
# of the repository azsupport"): the key azbsd.pub (repo_key), azbsd.conf with the url of
# that release by the variables of pkg, azbsd${VERSION_MAJOR}.${VERSION_MINOR}-amd64v<N>, and
# the line PKG_RWHICH_DATABASE = NO in pkg.conf (repo_rwhich; an azbsd.conf there already
# stays as it is), azsupport.conf with enabled: no (repo_before_off), pkg update -f -r azbsd
# and its catalog checked by pkg rquery (pkg update leaves with 0 after "Invalid signature,
# removing repository."). The packages are not touched: pkg upgrade -r azbsd moves them, then
# pkg delete azsupport (it says so). A url of a snapshot (<release>-<YYMMDDHHMM>,
# <release>-<YYYYMMDD>-<HHMM>) is a choice: left as it is. Status 0: no repository azsupport
# enabled, or moved; 1: one that stays, and why is said.
repo_migrate() {
    repo_before_on || return 0
    _rm_u="$(sed -n 's/.*url[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$AZBSD_REPO_CONF_BEFORE" | head -n 1)"
    _rm_o="${_rm_u##*/}"
    # its level, and -candidate: v3 of azsupport-fbsd15-amd64v3 and of azsupport-fbsd15-amd64-v3
    _rm_l="$(printf '%s\n' "$_rm_o" | sed -n 's#^azsupport-fbsd[0-9][0-9]*-amd64-\{0,1\}\(v[0-9]\)\(-candidate\)\{0,1\}$#\1\2#p')"
    if [ -z "$_rm_l" ]; then
        say "$AZBSD_REPO_CONF_BEFORE: the repository azsupport of before 13.12.2026, its url ${_rm_u:-none} not that of a release (a snapshot is a choice): left as it is; the move to azbsd by hand: the README of azsupport/ports, \"A server of the repository azsupport\""
        return 1
    fi
    _rm_n="azbsd$(os_version)-amd64$_rm_l"
    _rm_nu="${_rm_u%/*}/azbsd\${VERSION_MAJOR}.\${VERSION_MINOR}-amd64$_rm_l"
    if ! fetch -q -o /dev/null "${_rm_u%/*}/$_rm_n/meta.conf" 2>/dev/null; then
        say "$AZBSD_REPO_CONF_BEFORE: the repository azsupport of before 13.12.2026 ($_rm_o); $_rm_n, the release of FreeBSD $(os_version), is not there (${_rm_u%/*}/$_rm_n/meta.conf does not download): left as it is"
        return 1
    fi
    [ "$(id -u)" = 0 ] || { say "$AZBSD_REPO_CONF_BEFORE: the repository azsupport of before 13.12.2026 ($_rm_o) moves to azbsd, $_rm_n: as root"; return 1; }
    say "$AZBSD_REPO_CONF_BEFORE: the repository azsupport of before 13.12.2026 ($_rm_o) moves to azbsd, $_rm_n"
    if [ -f "$AZBSD_REPO_CONF" ]; then
        say "$AZBSD_REPO_CONF is there already: left as it is"
    else
        repo_key || true
        repo_url_v="$_rm_nu" repo_url_why="" repo_url_rel="$_rm_n"
        { mkdir -p "$(dirname "$AZBSD_REPO_CONF")" && repo_conf > "$AZBSD_REPO_CONF"; } || { say "cannot write $AZBSD_REPO_CONF"; return 1; }
        say "wrote $AZBSD_REPO_CONF:"; cat "$AZBSD_REPO_CONF"
        say "pkg reads $_rm_n there on this FreeBSD $(os_version) (\${VERSION_MAJOR}.\${VERSION_MINOR}), after an upgrade of FreeBSD the release of the new version"
        repo_rwhich
    fi
    repo_before_off || return 1
    pkg update -f -r azbsd > /dev/null 2>&1
    if [ -z "$(pkg rquery -r azbsd '%n' 2>/dev/null | head -n 1)" ]; then
        say "the catalog of azbsd is not there after pkg update -f -r azbsd (a wrong key, no network?); the way back: enabled: yes in $AZBSD_REPO_CONF_BEFORE, rm $AZBSD_REPO_CONF, pkg update -f -r azsupport"
        return 1
    fi
    say "the repository azbsd: $(pkg rquery -r azbsd '%n' 2>/dev/null | grep -c .) packages; the packages of azsupport move to it with pkg upgrade -r azbsd, then pkg delete azsupport (the README of azsupport/ports, \"A server of the repository azsupport\")"
    return 0
}
# repo_key: the public key of the repository azbsd, freebsd/azbsd.pub of the fork (azbsd.pub next
# to this script, that of the checkout of the fork it is in, else that of master,
# fetched into $work), into $AZBSD_REPO_KEY; none: the one there before stays, and with no
# key at all azbsd.conf has signature_type "none"
repo_key() {
    _rk_d="$(cd "$(dirname "$0")" 2>/dev/null && pwd)"
    _rk_k=""
    for _rk_f in "$_rk_d/azbsd.pub" "$_rk_d/../freebsd/azbsd.pub"; do
        [ -f "$_rk_f" ] && { _rk_k="$_rk_f"; break; }
    done
    if [ -z "$_rk_k" ]; then
        _rk_u="https://raw.githubusercontent.com/azsupport/php-src/master/freebsd/azbsd.pub"
        mkdir -p "$work" || return 1
        if fetch -q -o "$work/azbsd.pub.new" "$_rk_u" 2>/dev/null; then
            mv "$work/azbsd.pub.new" "$work/azbsd.pub" && _rk_k="$work/azbsd.pub"
        else
            rm -f "$work/azbsd.pub.new"
            say "cannot fetch $_rk_u: no public key of the repository azbsd there"
        fi
    fi
    if [ -n "$_rk_k" ] && ! openssl pkey -pubin -in "$_rk_k" -noout > /dev/null 2>&1; then
        say "$_rk_k: not a public key in PEM, not taken"
        _rk_k=""
    fi
    if [ -n "$_rk_k" ]; then
        if cmp -s "$_rk_k" "$AZBSD_REPO_KEY"; then
            say "the public key of azbsd: $AZBSD_REPO_KEY, the same as $_rk_k"
        elif mkdir -p "$(dirname "$AZBSD_REPO_KEY")" && install -m 644 "$_rk_k" "$AZBSD_REPO_KEY"; then
            say "the public key of azbsd: $_rk_k into $AZBSD_REPO_KEY"
        else
            say "cannot write $AZBSD_REPO_KEY"
            return 1
        fi
        return 0
    fi
    if [ -s "$AZBSD_REPO_KEY" ]; then
        say "no other public key of azbsd: $AZBSD_REPO_KEY as it was"
        return 0
    fi
    say "no public key of azbsd: the repository without the check of the signature (signature_type \"none\")"
    return 1
}
if [ -n "$repo" ]; then
    [ "$(id -u)" = 0 ] || die "--repo writes $AZBSD_REPO_CONF: as root"
    cpu_level_find
    say "$cpu_level_why"
    repo_url_find
    [ -z "$repo_url_why" ] || { say "$repo_url_why"; exit 1; }
    repo_key
    mkdir -p "$(dirname "$AZBSD_REPO_CONF")" || exit 2
    repo_conf > "$AZBSD_REPO_CONF" || exit 2
    say "wrote $AZBSD_REPO_CONF:"; cat "$AZBSD_REPO_CONF"
    say "pkg reads $repo_url_rel there on this FreeBSD $(os_version) (\${VERSION_MAJOR}.\${VERSION_MINOR}), after an upgrade of FreeBSD the release of the new version"
    if [ -s "$AZBSD_REPO_KEY" ]; then say "pkg checks the signature of the catalog of azbsd with $AZBSD_REPO_KEY, SHA-256 $(key_sha256 "$AZBSD_REPO_KEY") (the README of https://github.com/azsupport/ports names it)"
    else say "the repository azbsd is without the check of the signature: no $AZBSD_REPO_KEY"; fi
    repo_rwhich
    if repo_before_on; then
        repo_before_off || exit 1
        say "the packages of azsupport move to azbsd with pkg upgrade -r azbsd, then pkg delete azsupport (the README of azsupport/ports, \"A server of the repository azsupport\")"
    fi
    pkg update -r azbsd || exit 1
    exit 0
fi

# rc_script: the rc.d script php_fpmXY, from the rc.d script php_fpm of the port
# lang/php84 (freebsd-ports f16b6dd0f7c1c3a2e0447e192e39e72f21d85eb0,
# lang/php84/files/php_fpm.in) with the names, the program, the configuration and
# the pid file of this version, so that the php-fpm of several versions run at once
rc_script() {
    sed -e "s|@S@|$short|g" -e "s|@AZ@|$php_prefix|g" <<'RCEOF'
#!/bin/sh
# php-fpm of PHP @S@ (the package php@S@ of azbsd-ports.sh of
# https://github.com/azsupport/php-src): the rc.d script php_fpm of the FreeBSD
# port lang/php84 with names of its own, so that the php-fpm of several versions
# of PHP run at once (php_fpm@S@_enable="YES" in /etc/rc.conf).

# PROVIDE: php_fpm@S@
# REQUIRE: LOGIN
# KEYWORD: shutdown

#
# Add the following line to /etc/rc.conf to enable php_fpm@S@:
# php_fpm@S@_enable (bool):        Set to "NO" by default.
#                               Set it to "YES" to enable php_fpm@S@
# php_fpm@S@_profiles (str):       Set to "" by default.
#                               Define your profiles here.
# php_fpm@S@_pid_prefix (str):     Set to "" by default.
#                               When using profiles manually assign value to "php_fpm@S@_"
#                               for prevent collision with other PIDs names.

. /etc/rc.subr

name="php_fpm@S@"
rcvar=php_fpm@S@_enable

start_precmd="php_fpm@S@_prestart"
restart_precmd="php_fpm@S@_checkconfig"
reload_precmd="php_fpm@S@_checkconfig"
command="@AZ@/sbin/php-fpm@S@"
configtest_cmd="php_fpm@S@_checkconfig"
_pidprefix="/var/run"
pidfile="${_pidprefix}/php-fpm@S@.pid"
required_files="@AZ@/etc/php@S@/php-fpm.conf"

load_rc_config "${name}"

: ${php_fpm@S@_enable="NO"}
: ${php_fpm@S@_umask=""}
: ${php_fpm@S@_svcj_options:="net_basic"}

if [ -n "$2" ]; then
        profile="$2"
        if [ "x${php_fpm@S@_profiles}" != "x" ]; then
                pidfile="${_pidprefix}/${php_fpm@S@_pid_prefix}php-fpm@S@-${profile}.pid"
                eval php_fpm@S@_configfile="\${php_fpm@S@_${profile}_configfile:-}"
                if [ "x${php_fpm@S@_configfile}" = "x" ]; then
                        echo "You must define a configuration file (php_fpm@S@_${profile}_configfile)"
                        exit 1
                fi
                required_files="${php_fpm@S@_configfile}"
                eval php_fpm@S@_enable="\${php_fpm@S@_${profile}_enable:-${php_fpm@S@_enable}}"
                php_fpm@S@_flags="-y ${php_fpm@S@_configfile} -g ${pidfile}"
        else
                echo "$0: extra argument ignored"
        fi
else
        if [ "x${php_fpm@S@_profiles}" != "x" -a "x$1" != "x" ]; then
                for profile in ${php_fpm@S@_profiles}; do
                        echo "===> php_fpm@S@ profile: ${profile}"
                        /usr/local/etc/rc.d/php_fpm@S@ $1 ${profile}
                        retcode="$?"
                        if [ "0${retcode}" -ne 0 ]; then
                                failed="${profile} (${retcode}) ${failed:-}"
                        else
                                success="${profile} ${success:-}"
                        fi
                done
                exit 0
        fi
fi

extra_commands="reload configtest logrotate"
sig_stop="QUIT"
sig_reload="USR2"
logrotate_cmd="php_fpm@S@_logrotate"

php_fpm@S@_logrotate() {
        if [ -z "$rc_pid" ]; then
                _run_rc_notrunning
                return 1
        fi
        echo "Rotating logs $name."
        kill -USR1 $rc_pid
}

php_fpm@S@_checkconfig()
{
        echo "Performing sanity check on php-fpm configuration:"
        eval ${command} ${php_fpm@S@_flags} -t
}

php_fpm@S@_prestart()
{
	php_fpm@S@_checkconfig
	checkconfig=$?
	if [ $checkconfig -ne 0  ]; then
		return $checkconfig
	fi

	if [ ! -z "$php_fpm@S@_umask"  ]; then
		echo "Setting umask to: ${php_fpm@S@_umask}"
		umask $php_fpm@S@_umask
	fi
}

run_rc_command "$1"
RCEOF
}

# the Apache module of the branch in modules.d of an Apache instance, not on by itself
mod_sample() {
    case "$branch" in 5.*) mn=php5_module ;; 7.*) mn=php7_module ;; *) mn=php_module ;; esac
    cat <<EOF
# PHP $branch as an Apache module (php$short of azbsd-ports.sh): copy this file to
# 280_mod_php$short.conf in modules.d of the Apache instance that is to load it
# (one PHP module per instance), then restart that instance.
LoadModule $mn libexec/apache24/libphp$short.so
<IfModule $mn>
    <FilesMatch "\.php\$">
        SetHandler application/x-httpd-php
    </FilesMatch>
    <FilesMatch "\.phps\$">
        SetHandler application/x-httpd-php-source
    </FilesMatch>
    DirectoryIndex index.php index.html
</IfModule>
EOF
}

# fetch_source: the source of the branch from the release freebsd-X.Y-latest of
# the fork, its SHA-256 checked, unpacked in $work; prints the tree
fetch_source() {
    mkdir -p "$work" || return 1
    f="php-$branch-fbsd-latest.tar.xz"
    u="$AZBSD_URL/releases/download/freebsd-$branch-latest/$f"
    echo "azbsd-ports: fetching $u" >&2
    rm -f "$work/$f" "$work/$f.sha256"
    fetch -q -o "$work/$f" "$u" && fetch -q -o "$work/$f.sha256" "$u.sha256" || return 1
    want="$(awk '{ print $1; exit }' "$work/$f.sha256")"
    got="$(sha256 -q "$work/$f")"
    [ -n "$want" ] && [ "$got" = "$want" ] || { echo "azbsd-ports: $f: SHA-256 $got, not $want of $f.sha256" >&2; return 1; }
    top="$(tar -tf "$work/$f" | head -n 1 | sed 's#/.*##')"
    [ -n "$top" ] || return 1
    rm -rf "${work:?}/$top"
    tar -xf "$work/$f" -C "$work" || return 1
    echo "$work/$top"
}

# package_php <source tree> <stage>: the package phpXY-static (everything built
# into one PHP) of what make install put into the stage, with the files of the
# package added (see the head); the prefix and the options are those of the
# configure script $out_abs
package_php() {
    php_prefix="$(sed -n "s/^'--prefix=\([^']*\)' \\\\\$/\1/p" "$out_abs" | tail -n 1)"
    [ -n "$php_prefix" ] || { say "no --prefix in $out_abs"; return 1; }
    src="$1"; st="$2"; pt="$2$php_prefix"; etc="$2$php_prefix/etc/php$short"
    ver="$(sed -n 's/^#define PHP_VERSION "\([^"]*\)".*/\1/p' "$src/main/php_version.h")"
    [ -n "$ver" ] || { say "no PHP version in $src/main/php_version.h"; return 1; }
    pn="php$short-static" origin="azbsd/php$short-static" mode=static
    mkdir -p "$etc" || return 1
    cp "$src/php.ini-production" "$src/php.ini-development" "$etc/" && cp "$src/php.ini-production" "$etc/php.ini" || return 1
    configs="$php_prefix/etc/php$short/php.ini"
    if [ -x "$pt/sbin/php-fpm$short" ]; then
        # php-fpm.conf and the pool www of this version: their own pid file, log and socket
        sed -e "s|^;*pid = .*|pid = /var/run/php-fpm$short.pid|" -e "s|^;*error_log = .*|error_log = /var/log/php-fpm$short.log|" \
            "$etc/php-fpm.conf.default" > "$etc/php-fpm.conf" || return 1
        pool="$etc/php-fpm.conf"
        if [ -f "$etc/php-fpm.d/www.conf.default" ]; then
            cp "$etc/php-fpm.d/www.conf.default" "$etc/php-fpm.d/www.conf" || return 1
            pool="$etc/php-fpm.d/www.conf"
            configs="$configs $php_prefix/etc/php$short/php-fpm.d/www.conf"
        fi
        sed -i '' -e "s|^listen = .*|listen = /var/run/php-fpm$short.sock|" -e "s|^;*listen.owner = .*|listen.owner = www|" \
            -e "s|^;*listen.group = .*|listen.group = www|" -e "s|^;*listen.mode = .*|listen.mode = 0660|" "$pool" || return 1
        configs="$configs $php_prefix/etc/php$short/php-fpm.conf"
        mkdir -p "$st/usr/local/etc/rc.d" && rc_script > "$st/usr/local/etc/rc.d/php_fpm$short" &&
            chmod 755 "$st/usr/local/etc/rc.d/php_fpm$short" || return 1
    fi
    if [ -f "$st/usr/local/libexec/apache24/libphp$short.so" ]; then
        mkdir -p "$st/usr/local/etc/apache24/modules.d" &&
            mod_sample > "$st/usr/local/etc/apache24/modules.d/280_mod_php$short.conf.sample" || return 1
    fi
    # what the build left in the stage outside the package: the run and log
    # directories of FPM (/var), an httpd.conf of apxs
    rm -rf "$st/var" "$st/usr/local/etc/apache24/httpd.conf"*
    m="$work/meta-$pn"; pl="$work/plist-$pn"
    rm -rf "$m"; mkdir -p "$m" || return 1
    (cd "$st" && find . ! -type d | sed 's#^\.##' | LC_ALL=C sort) > "$pl.files" || return 1
    for c in $configs; do grep -qx -- "$c" "$pl.files" || { say "no $c in the stage"; return 1; }; done
    # the files, the config files with @config
    awk -v c=" $configs " 'index(c, " " $0 " ") { print "@config " $0; next } { print }' "$pl.files" > "$pl" || return 1
    # the packages of /usr/local/azbsd it is built with (those of the static tree its
    # configure script names), and the options
    deps=""
    # imagemagick7: ImageMagick7 when installed from a repository of before 17.12.2026 (before the ports of
    # azsupport/ports took their names in lower case)
    for d in azbsd imagemagick7 ImageMagick7 public_suffix_list; do
        pkg info -e "$d" || continue
        case "$d" in
            azbsd) grep -q -- "^PKG_CONFIG='$AZS/bin/pkg-config'" "$out_abs" || continue ;;
            # the list the libpsl of the bundled curl reads at run time
            public_suffix_list) grep -q -- "^'--with-curl=bundled'" "$out_abs" || continue ;;
            imagemagick7|ImageMagick7) grep -q -- "^'--with-imagick=$AZS'" "$out_abs" || continue ;;
        esac
        deps="$deps $d=$(pkg query %o "$d")=$(pkg query %v "$d")"
    done
    opts="$(sed -n "s/^'\(--[^']*\)' \\\\\$/\1/p" "$out_abs" | tr '\n' ' ' | sed 's/ *$//')"
    stamp="${AZBSD_STAMP:-$(date -u +%y%m%d%H)}"
    cflags="$(sed -n "s/^CFLAGS='\([^']*\)'.*/\1/p" "$out_abs")"
    files="bin/php$short, sbin/php-fpm$short with the rc.d script php_fpm$short, etc/php$short, the Apache module libphp$short.so"
    comment="PHP $branch of azsupport/php-src (php$short, php-fpm$short, libphp$short.so), static"
    desc="PHP $branch of https://github.com/azsupport/php-src, built by azbsd-ports.sh: $files, in the place of the package of the port. Static: its extensions are built into it, linked with the static libraries of $AZS; it takes the place of php$short of pkg mode (the core with the packages php$short-*), pkg installs one of the two. configure: $opts"
    # +MANIFEST (JSON, written by the shell: no python on a server needed)
    {
        printf '{\n "name": %s,\n "origin": %s,\n "version": %s,\n' "$(js "$pn")" "$(js "$origin")" "$(js "${ver}_$stamp")"
        printf ' "comment": %s,\n' "$(js "$comment")"
        printf ' "desc": %s,\n' "$(js "$desc")"
        printf ' "maintainer": "github@azsupport.com",\n "www": "https://github.com/azsupport/php-src",\n "prefix": %s,\n' "$(js "$php_prefix")"
        printf ' "licenselogic": "single",\n "licenses": ["PHP301"],\n "categories": ["lang", "azbsd"],\n "deps": {'
        sep=""
        for d in $deps; do
            dn="${d%%=*}"; dr="${d#*=}"
            printf '%s\n  %s: {"origin": %s, "version": %s}' "$sep" "$(js "$dn")" "$(js "${dr%%=*}")" "$(js "${dr#*=}")"
            sep=","
        done
        printf '\n },\n "annotations": {"configure": %s, "cflags": %s, "mode": %s, "built_by": %s}\n}\n' "$(js "$opts")" "$(js "$cflags")" "$(js "$mode")" "$(js "azbsd-ports.sh $AZBSD_PORTS_VERSION")"
    } > "$m/+MANIFEST" || return 1
    rm -f "$work/$pn"-[0-9]*.pkg
    pkg create -m "$m" -p "$pl" -r "$st" -o "$work" > "$work/create-$pn.log" 2>&1 ||
        { cat "$work/create-$pn.log"; return 1; }
    pkgfile="$(ls "$work/$pn"-[0-9]*.pkg | head -n 1)"
    [ -f "$pkgfile" ]
}


# --package <branch> <source tree> <stage> <configure script>: the package
# phpXY-static of a build that make install put into the stage, everything built
# into one PHP (tools/build-test.sh); the script has the options and the
# environment of the build, as the one this menu writes. Into AZBSD_PORTS_WORK; the
# package file goes to stdout.
if [ -n "$pkg_branch" ]; then
    branch="$pkg_branch"; short="$(echo "$pkg_branch" | tr -d .)"; out_abs="$pkg_cfg"; batch=1
    mkdir -p "$work" || exit 2
    package_php "$pkg_src" "$pkg_stage" >&2 || die "no package of $pkg_stage"
    echo "$pkgfile"
    exit 0
fi

if [ -z "$branch" ] && [ -f main/php_version.h ]; then
    branch="$(awk '$2 == "PHP_MAJOR_VERSION" { a = $3 } $2 == "PHP_MINOR_VERSION" { b = $3 }
        END { if (a != "") print a "." b }' main/php_version.h)"
fi

if [ -z "$batch" ] && [ -z "$list" ]; then
    DIALOG="${DIALOG:-$(command -v bsddialog || command -v dialog)}"
    [ -n "$DIALOG" ] || die "neither bsddialog nor dialog found (FreeBSD 13: dialog is in the base system)"
    [ -t 0 ] || die "the menu needs a terminal (or use --batch)"
fi
# the button Options needs the items that are on in the answer of Help
# (--help-status): bsddialog 1.0 and later (FreeBSD 14 and later), and dialog
opt_button=""
if [ -n "${DIALOG:-}" ]; then
    case "$("$DIALOG" --version 2>&1)" in
        *"Version: 0."*) ;;
        *) opt_button=1 ;;
    esac
fi
# the answer of the dialog comes on stderr, the dialog itself goes to the terminal
# shellcheck disable=SC2069
dlg() { "$DIALOG" --backtitle "$backtitle" "$@" 2>&1 >/dev/tty; }

# --- the menu of the packages of azbsd (outside a PHP source tree, no branch named) ----
# Every package of the repository azbsd: the ready one (its version; Options: what it
# is built with, for PHP the configure options of its annotation "configure"); for
# each version of PHP the core phpXY of pkg mode, its Apache module apache24-phpXY (the
# package of www/mod_phpXY) and the packages of its extensions (phpXY-<module>) the
# repository has, and phpXY-static, ready or built here with the menu of the branch
# and its own options (one of the two: phpXY with apache24-phpXY, or phpXY-static);
# then pkg install of the ready ones
# (yt-dlp without -r azbsd: its Python packages are those of the repository of
# FreeBSD, and pkg takes yt-dlp of azbsd by its priority), and the menu of each build
# (its BUILD makes the package phpXY-static and offers to install it).
azbsd_packages_menu() {
    backtitle="azbsd-ports $AZBSD_PORTS_SHORT  $AZBSD_PORTS_SITES"
    [ "$(id -u)" = 0 ] || die "the packages are installed with pkg: run it as root"
    repo_migrate || [ -f "$AZBSD_REPO_CONF" ] ||
        die "the repository azsupport of before 13.12.2026 stays as it is (above), and this script needs the repository azbsd"
    if [ ! -f "$AZBSD_REPO_CONF" ]; then
        cpu_level_find
        repo_url_find
        [ -z "$repo_url_why" ] || die "$repo_url_why"
        dlg --title "The repository azbsd" --yesno "There is no repository azbsd ($AZBSD_REPO_CONF). Write it, for this CPU (x86-64-$(cpu_level)) and this FreeBSD $(os_version), the release $repo_url_rel (pkg fills in \${VERSION_MAJOR}.\${VERSION_MINOR}: after an upgrade of FreeBSD, the release of the new version)?

$(repo_conf)" 0 0 || die "no repository azbsd: sh azbsd-ports.sh --repo writes it"
        repo_key
        mkdir -p "$(dirname "$AZBSD_REPO_CONF")" && repo_conf > "$AZBSD_REPO_CONF" || die "cannot write $AZBSD_REPO_CONF"
        repo_rwhich
    fi
    pkg update -r azbsd > /dev/null 2>&1 || say "pkg update -r azbsd failed: the list of the repository may be old"
    mt="$(mktemp -d)" || exit 2
    pkg rquery -r azbsd '%n	%v	%c' > "$mt/ready" 2>/dev/null
    # the names the repository has (ImageMagick6, ImageMagick7 and GraphicsMagick in one of before
    # 17.12.2026, when the ports of azsupport/ports took their names in lower case): those it has not
    # are not shown
    names="azbsd curl ffmpeg imagemagick6 imagemagick7 graphicsmagick ImageMagick6 ImageMagick7 GraphicsMagick mc yt-dlp"
    for b in $BRANCHES; do
        s_="$(echo "$b" | tr -d .)"
        # pkg mode: the core phpXY, its Apache module, the packages of its extensions
        # of the repository (phpXY-<module>); then the static PHP phpXY-static
        names="$names php$s_ apache24-php$s_ $(awk -F '	' -v p="php$s_-" 'index($1, p) == 1 && $1 != p "static" { print $1 }' "$mt/ready" |
            LC_ALL=C sort | tr '\n' ' ')php$s_-static"
    done
    focus="" checked=" " chosen=" "
    while :; do
        set --
        for n in $names; do
            rv="$(awk -F '	' -v n="$n" '$1 == n { print $2 }' "$mt/ready")"
            rc_="$(awk -F '	' -v n="$n" '$1 == n { print $3 }' "$mt/ready")"
            iv="$(pkg query '%v' "$n" 2>/dev/null)"
            if [ -n "$rv" ]; then
                st_=off; case "$checked" in *" $n "*) st_=on ;; esac
                set -- "$@" "$n" "ready $rv${iv:+, installed $iv}" "$st_" "$rc_ (Options: what it is built with)"
            fi
            case "$n" in
                php*-static)
                    st_=off; case "$checked$chosen" in *" $n.build "*) st_=on ;; esac
                    d_="build here: Options chooses its modules"
                    case "$chosen" in *" $n.build "*) d_="build here with the modules chosen" ;; esac
                    v_="${n#php}"
                    set -- "$@" "$n.build" "$d_${iv:+, installed $iv}" "$st_" \
                        "PHP $(echo "${v_%-static}" | sed 's/^\(.\)/\1./'), static: Options opens the menu of its modules and their options; OK builds the package $n here" ;;
            esac
        done
        [ -n "$focus" ] || focus="$1"
        res="$(dlg --title "The packages of azbsd" --item-help --separate-output --default-item "$focus" \
            --help-button --help-label Options --help-status --help-tags --checklist \
            "Space chooses: the ready package, or for phpXY-static a build here (one of the two); per version phpXY of pkg mode (with apache24-phpXY and its packages phpXY-<module>) or phpXY-static. Options: what the ready one under the cursor is built with." \
            0 0 0 "$@")"
        rc=$?
        case "$rc" in
            0) ;;
            2|4)
                set -- $(printf '%s\n' "${res#HELP }" | tr -d "\"'")
                ftag="${1:-}"
                [ $# -gt 0 ] && shift
                checked=" $* "
                [ -n "$ftag" ] && focus="$ftag"
                case "$ftag" in
                    *.build)
                        # the menu of the modules of that version: the choices are
                        # saved, and OK builds the package with them
                        b_="$(echo "${ftag%.build}" | sed 's/^php//; s/-static$//; s/^\(.\)/\1./')"
                        if AZBSD_PORTS_CHOOSE=1 sh "$0" "$b_"; then
                            case "$chosen" in *" $ftag "*) ;; *) chosen="$chosen$ftag " ;; esac
                        fi ;;
                    "") ;;
                    *)
                        {
                            pkg rquery -r azbsd '%n-%v: %c' "$ftag"
                            echo
                            pkg rquery -r azbsd '%e' "$ftag" | fold -s -w 76
                            o="$(pkg rquery -r azbsd '%At	%Av' "$ftag" | awk -F '	' '$1 == "configure" { print $2 }')"
                            if [ -n "$o" ]; then echo; echo "configure:"; printf '%s\n' $o | sed 's/^/    /'; fi
                            c="$(pkg rquery -r azbsd '%At	%Av' "$ftag" | awk -F '	' '$1 == "cflags" || $1 == "cputype" || $1 == "mode" { print $1 ": " $2 }')"
                            [ -n "$c" ] && { echo; echo "$c"; }
                            d="$(pkg rquery -r azbsd '%dn-%dv' "$ftag" | tr '\n' ' ')"
                            [ -n "$d" ] && { echo; echo "depends on: $d"; }
                        } > "$mt/opts" 2>&1
                        dlg --title "$ftag" --textbox "$mt/opts" 0 0 ;;
                esac
                continue ;;
            *) rm -rf "$mt"; command -v clear >/dev/null 2>&1 && clear; say "nothing done"; exit 1 ;;
        esac
        sel=" $(printf '%s' "$res" | tr -d '"' | tr '\n' ' ') "
        both=""
        for n in $names; do
            case "$sel" in *" $n "*) case "$sel" in *" $n.build "*) both="$both $n" ;; esac ;; esac
        done
        # per version the core of pkg mode (with the packages of its extensions) or the
        # static PHP, one of the two kinds of openssl, a module or its variant with
        # OpenSSL (phpXY-<module>-openssl), one of the four packages of redis
        # (phpXY-redis without compression, -redis-lz4, -redis-zstd, -redis-lz4-zstd),
        # one of the packages of swoole of 8.1 to 8.4 (phpXY-swoole, -swoole-sqlite with
        # the coroutine PDO SQLite; of 8.1 both also -openssl) and php56-gd or
        # php56-gd-t1lib: pkg would refuse both (the same files); the
        # modules on mysqlnd all with the variant or all without it, as the variants
        # go with phpXY-mysqlnd-openssl and the others with phpXY-mysqlnd (swoole of
        # 7.4 only: swoole 6.1 and 6.2 of the ports need no mysqlnd, and 8.2 to 8.4
        # have no php8X-swoole-openssl, azsupport/ports e103486)
        mixed=""
        for b in $BRANCHES; do
            s_="$(echo "$b" | tr -d .)"
            case "$sel" in
                *" php$s_-openssl "*) case "$sel" in *" php$s_-openssl-legacy "*) mixed="$mixed php$s_-openssl+php$s_-openssl-legacy" ;; esac ;;
            esac
            for n in $sel; do
                case "$n" in php"$s_"-swoole-*-openssl | php"$s_"-swoole-openssl) [ "$s_" = 74 ] || continue ;; esac
                case "$n" in php"$s_"-?*-openssl) ;; *) continue ;; esac
                case "$sel" in *" ${n%-openssl} "*) mixed="$mixed ${n%-openssl}+$n" ;; esac
            done
            o_="" d_="" ms_="mysqlnd mysql mysqli pdo_mysql openswoole"
            [ "$s_" = 74 ] && ms_="$ms_ swoole"
            for m_ in $ms_; do
                case "$sel" in *" php$s_-$m_-openssl "*) o_="$o_+php$s_-$m_-openssl" ;; esac
                case "$sel" in *" php$s_-$m_ "*) d_="$d_+php$s_-$m_" ;; esac
            done
            if [ -n "$o_" ] && [ -n "$d_" ]; then mixed="$mixed ${d_#+}$o_"; fi
            r_=""
            for m_ in redis redis-lz4 redis-zstd redis-lz4-zstd; do
                case "$sel" in *" php$s_-$m_ "*) r_="$r_+php$s_-$m_" ;; esac
            done
            case "$r_" in +*+*) mixed="$mixed ${r_#+}" ;; esac
            w_=""
            for m_ in swoole swoole-openssl swoole-sqlite swoole-sqlite-openssl; do
                case "$sel" in *" php$s_-$m_ "*) w_="$w_+php$s_-$m_" ;; esac
            done
            [ "$s_" = 74 ] || case "$w_" in +*+*) mixed="$mixed ${w_#+}" ;; esac
            case "$sel" in *" php$s_-gd "*) case "$sel" in *" php$s_-gd-t1lib "*) mixed="$mixed php$s_-gd+php$s_-gd-t1lib" ;; esac ;; esac
            case "$sel" in *" php$s_-static "*|*" php$s_-static.build "*) ;; *) continue ;; esac
            for n in $names; do
                case "$n" in php"$s_"-static) continue ;; php"$s_"|php"$s_"-*|apache24-php"$s_") ;; *) continue ;; esac
                case "$sel" in *" $n "*) mixed="$mixed $n+php$s_-static" ;; esac
            done
        done
        if [ -n "$both" ]; then
            dlg --title "One of the two" --msgbox "Ready or built here, not both:$both" 0 0
            continue
        fi
        if [ -n "$mixed" ]; then
            dlg --title "One of the two" --msgbox "Per version phpXY of pkg mode (with apache24-phpXY and its packages phpXY-<module>) or phpXY-static, phpXY-openssl or phpXY-openssl-legacy, phpXY-<module> or phpXY-<module>-openssl, one of phpXY-redis, phpXY-redis-lz4, phpXY-redis-zstd and phpXY-redis-lz4-zstd, one of phpXY-swoole and phpXY-swoole-sqlite (of 8.1 also with -openssl), and php56-gd or php56-gd-t1lib, not both; the modules on mysqlnd (mysqlnd, mysqli, pdo_mysql, mysql, openswoole, swoole of 7.4) all with -openssl or all without it:$mixed" 0 0
            continue
        fi
        break
    done
    ready="" builds=""
    for n in $names; do
        case "$sel" in *" $n "*) ready="$ready $n" ;; esac
        case "$sel" in *" $n.build "*) v_="${n#php}"; builds="$builds ${v_%-static}" ;; esac
    done
    # the versions whose modules were chosen with Options: built with those choices
    # (--batch), then the question whether to install the package
    rm -rf "$mt"
    command -v clear >/dev/null 2>&1 && clear
    [ -n "$ready$builds" ] || { say "nothing chosen"; exit 0; }
    if [ -n "$ready" ]; then
        r_="" y_=""
        for n in $ready; do
            case "$n" in yt-dlp) y_=1 ;; *) r_="$r_ $n" ;; esac
        done
        if [ -n "$r_" ]; then
            say "pkg install -r azbsd$r_"
            # shellcheck disable=SC2086
            pkg install -r azbsd $r_ || die "pkg install -r azbsd$r_ failed"
        fi
        if [ -n "$y_" ]; then
            say "pkg install yt-dlp"
            pkg install yt-dlp || die "pkg install yt-dlp failed"
        fi
    fi
    for v in $builds; do
        b="$(echo "$v" | sed 's/^\(.\)/\1./')"
        case "$chosen" in
            *" php$v-static.build "*)
                say "PHP $b: the package php$v-static with the modules chosen ($db/php$v.options)"
                if sh "$0" --batch --build "$b"; then
                    f_="$(ls -t "$work/php$v-static"-[0-9]*.pkg 2>/dev/null | head -n 1)"
                    if [ -n "$f_" ] && dlg --title "php$v-static" --yesno "Install ${f_##*/} into the system now (pkg add)?" 0 0; then
                        command -v clear >/dev/null 2>&1 && clear
                        pkg add "$f_" || say "pkg add $f_ failed"
                    else
                        command -v clear >/dev/null 2>&1 && clear
                        say "not installed: pkg add $f_"
                    fi
                else
                    say "PHP $b: not built"
                fi ;;
            *)
                say "PHP $b: its menu (BUILD there makes the package and offers to install it)"
                sh "$0" "$b" || say "PHP $b: not built" ;;
        esac
    done
    exit 0
}

if [ -z "$branch" ]; then
    [ -z "$batch" ] && [ -z "$list" ] || die "not in a PHP source tree: name the branch (sh azbsd-ports.sh 8.4)"
    azbsd_packages_menu
fi
case " $BRANCHES " in
    *" $branch "*) ;;
    *) die "PHP $branch is no branch of this fork ($BRANCHES)" ;;
esac
short="$(echo "$branch" | tr -d .)"
backtitle="azbsd-ports $AZBSD_PORTS_SHORT  $AZBSD_PORTS_SITES"
# the choices saved by this script under its names before: azsupport-ports.sh (until
# 13.12.2026, /var/db/azsupport-ports) and php-menu.sh (/var/db/php-menu)
olddb=""
if [ ! -f "$db/php$short.options" ]; then
    for _od in /var/db/azsupport-ports /var/db/php-menu; do
        [ -f "$_od/php$short.options" ] && { olddb="$_od"; break; }
    done
fi

tmp="$(mktemp -d)" || exit 2
trap 'rm -rf "$tmp"' EXIT
trap 'exit 1' INT TERM HUP

# --- the data of this branch ------------------------------------------------------
# screens: order id kind parent show-if title
# items:   screen-order item-order screen id default on off description help
# rels:    R|X item other why;  dyn: item rule;  defon: item;  owned: option
# vals_def: value default when description arguments help;  newitems: item
# tpls: template title description;  tpl_items: template item 1|0
menu_data | awk -F '\t' -v b="$branch" -v d="$tmp" '
    function v(x,   p) { split(x, p, "."); return p[1] * 100 + p[2] }
    function inspan(s,   p) {
        if (s == "*" || s == b) return 1
        if (s ~ /\+$/) return v(b) >= v(substr(s, 1, length(s) - 1))
        if (index(s, "-")) { split(s, p, "-"); return v(b) >= v(p[1]) && v(b) <= v(p[2]) }
        return 0
    }
    !inspan($1) { next }
    $2 == "S" { so[$4] = $3; t = $8; gsub(/%B/, b, t)
                print $3 "\t" $4 "\t" $5 "\t" $6 "\t" $7 "\t" t > (d "/screens.u") }
    $2 == "I" { n++; il[n] = $0 }
    $2 == "R" || $2 == "X" { print $2 "\t" $3 "\t" $4 "\t" $5 > (d "/rels") }
    $2 == "D" { print $3 "\t" $4 > (d "/dyn") }
    $2 == "E" { print $3 > (d "/defon") }
    $2 == "O" { print $3 > (d "/owned") }
    $2 == "V" { print $3 "\t" $4 "\t" $5 "\t" $6 "\t" $7 "\t" $8 > (d "/vals_def") }
    $2 == "N" { print $3 > (d "/newitems") }
    $2 == "T" { print $3 "\t" $4 "\t" $5 > (d "/tpls") }
    $2 == "U" { print $3 "\t" $4 "\t" $5 > (d "/tpl_items") }
    END {
        for (i = 1; i <= n; i++) {
            split(il[i], f, "\t")
            print so[f[3]] "\t" f[4] "\t" f[3] "\t" f[5] "\t" f[6] "\t" f[7] "\t" f[8] "\t" f[9] "\t" f[10] > (d "/items.u")
        }
    }'
for f in rels dyn defon owned vals_def newitems tpls tpl_items; do [ -f "$tmp/$f" ] || : > "$tmp/$f"; done
sort -t "$TAB" -k1,1 "$tmp/screens.u" > "$tmp/screens"
sort -t "$TAB" -k1,1 -k2,2 "$tmp/items.u" > "$tmp/items"
[ -s "$tmp/items" ] || die "no menu data for PHP $branch"

# --- the state: the items that are on, " A B C " ---------------------------------------
# The engine (one awk run) answers from the data and the state: an item counts
# ("active") when it is on, its parent counts (REDIS for REDIS.LZ4) and the
# show-if of its screen holds (ITEM=0 or ITEM=1; no screen has one at present).
ON=" "
is_on() { case "$ON" in *" $1 "*) return 0 ;; esac; return 1; }
set_on() { is_on "$1" || ON="$ON$1 "; }
set_off() { case "$ON" in *" $1 "*) ON="${ON%%" $1 "*} ${ON#*" $1 "}" ;; esac; }

engine() {
    awk -F '\t' -v mode="$1" -v on="$ON" -v d="$tmp" '
    # the parent of an item: the item its screen belongs to (PDO for PDO_MYSQL),
    # else the part of its id before the dot
    function parent(id,   p) {
        p = sparent[scr[id]]
        if (p != "" && p != "-") return p
        p = id; if (index(p, ".")) { sub(/\..*/, "", p); return p } return ""
    }
    function act(id,   p, c, x) {
        if (!(id in st)) return 0
        p = parent(id)
        if (p != "" && !act(p)) return 0
        c = sshow[scr[id]]
        if (c ~ /=0$/) { x = c; sub(/=0$/, "", x); if (x in st) return 0 }
        if (c ~ /=1$/) { x = c; sub(/=1$/, "", x); if (!(x in st)) return 0 }
        return 1
    }
    function shown(id,   s) {
        if (!index(id, ".")) return id
        s = id; sub(/^[^.]*\./, "", s); sub(/^F_/, "", s)
        return parent(id) " " s
    }
    function onset(   s, i) { s = " "; for (i = 1; i <= n; i++) if (ids[i] in st) s = s ids[i] " "; return s }
    BEGIN {
        while ((getline l < (d "/screens")) > 0) {
            split(l, f, "\t"); sn++; sids[sn] = f[2]; skind[f[2]] = f[3]; sparent[f[2]] = f[4]; sshow[f[2]] = f[5]
        }
        while ((getline l < (d "/items")) > 0) {
            split(l, f, "\t"); n++; ids[n] = f[4]; scr[f[4]] = f[3]; desc[f[4]] = f[8]; help[f[4]] = f[9]
            onv[f[4]] = (f[6] == "-" ? "" : f[6]); offv[f[4]] = (f[7] == "-" ? "" : f[7])
        }
        while ((getline l < (d "/rels")) > 0) { split(l, f, "\t"); r++; rk[r] = f[1]; ra[r] = f[2]; ro[r] = f[3]; rw[r] = f[4] }
        k = split(on, w, " ")
        for (i = 1; i <= k; i++) st[w[i]] = 1

        if (mode == "radios") {         # exactly one item on in every radio screen
            for (s = 1; s <= sn; s++) {
                if (skind[sids[s]] != "radio") continue
                first = ""; cnt = 0
                for (i = 1; i <= n; i++) {
                    if (scr[ids[i]] != sids[s]) continue
                    if (first == "") first = ids[i]
                    if (ids[i] in st) { if (++cnt > 1) delete st[ids[i]] }
                }
                if (!cnt && first != "") st[first] = 1
            }
            print onset()
        } else if (mode == "closure") {   # turn on what the active items need
            for (pass = 0; pass < 20; pass++) {
                ch = 0
                for (i = 1; i <= r; i++)
                    if (rk[i] == "R" && act(ra[i]) && !(ro[i] in st)) {
                        st[ro[i]] = 1; ch = 1
                        print "MSG\t" shown(ro[i]) " turned on: " shown(ra[i]) " needs it (" rw[i] ")"
                    }
                if (!ch) break
            }
            print "ON\t" onset()
        } else if (mode == "conflicts") {
            for (i = 1; i <= r; i++)
                if (rk[i] == "X" && act(ra[i]) && act(ro[i]) && !((ro[i] SUBSEP ra[i]) in seen)) {
                    seen[ra[i] SUBSEP ro[i]] = 1
                    print shown(ra[i]) " and " shown(ro[i]) " cannot go together (" rw[i] ")"
                }
        } else if (mode == "options") {  # the configure options of the choices
            for (i = 1; i <= n; i++) {
                id = ids[i]; p = parent(id)
                if (p != "" && !act(p)) continue
                c = sshow[scr[id]]
                if (c ~ /=0$/) { x = c; sub(/=0$/, "", x); if (x in st) continue }
                if (c ~ /=1$/) { x = c; sub(/=1$/, "", x); if (!(x in st)) continue }
                a = (id in st) ? onv[id] : offv[id]
                k = split(a, w, " ")
                for (j = 1; j <= k; j++) print w[j]
            }
        } else if (mode ~ /^visible /) {  # does a screen of options show now
            s = mode; sub(/^visible /, "", s)
            ok = (sparent[s] == "-" || act(sparent[s]))
            c = sshow[s]
            if (c ~ /=0$/) { x = c; sub(/=0$/, "", x); if (x in st) ok = 0 }
            if (c ~ /=1$/) { x = c; sub(/=1$/, "", x); if (!(x in st)) ok = 0 }
            print ok ? 1 : 0
        } else if (mode ~ /^active /) {   # is one of these items active
            s = mode; sub(/^active /, "", s); k = split(s, w, " "); ok = 0
            for (j = 1; j <= k; j++) if (act(w[j])) ok = 1
            print ok
        } else if (mode == "list") {
            for (i = 1; i <= n; i++) printf "%-10s %-20s %-3s %s\n", scr[ids[i]], ids[i], (act(ids[i]) ? "on" : "off"), desc[ids[i]]
        } else if (mode == "packages") { # what the help of the active items names as "package foo"
            for (i = 1; i <= n; i++) {
                if (!act(ids[i])) continue
                k = split(help[ids[i]], w, " ")
                for (j = 1; j < k; j++) {
                    x = w[j]; sub(/^\(/, "", x)
                    if (x != "package" && x != "packages") continue
                    one = (x == "package")
                    for (m = j + 1; m <= k; m++) {
                        x = w[m]; last = (x ~ /[;:,.)]$/); sub(/[;:,.)]+$/, "", x)
                        if (x !~ /^[A-Za-z0-9_+-][A-Za-z0-9_.+-]*$/) break
                        pk[x] = 1
                        if (last || one) break
                    }
                }
            }
            for (x in pk) print x
        } else if (mode == "help") {     # the dialog lines: screen, tag, description, help, has screens
            for (i = 1; i <= r; i++) {
                # (not the item of its own screen: a PDO driver needs PDO, it is on that screen)
                if (rk[i] == "R" && ro[i] != parent(ra[i])) needs[ra[i]] = needs[ra[i]] (needs[ra[i]] == "" ? "" : ", ") shown(ro[i])
                if (rk[i] == "X") excl[ra[i]] = excl[ra[i]] (excl[ra[i]] == "" ? "" : ", ") shown(ro[i])
            }
            for (s = 1; s <= sn; s++) if (sparent[sids[s]] != "-") kids[sparent[sids[s]]] = 1
            for (i = 1; i <= n; i++) {
                id = ids[i]; tag = id; p = parent(id)
                if (index(tag, ".")) { sub(/^[^.]*\./, "", tag); sub(/^F_/, "", tag) }
                else if (p != "" && index(tag, p "_") == 1) tag = substr(tag, length(p) + 2)
                h = (help[id] == "-" ? "" : help[id])
                if (needs[id] != "") h = h (h == "" ? "" : "; ") "needs " needs[id]
                if (excl[id] != "") h = h (h == "" ? "" : "; ") "not with " excl[id]
                print scr[id] "\t" id "\t" tag "\t" desc[id] "\t" (h == "" ? " " : h) "\t" ((id in kids) ? 1 : 0)
            }
        }
    }'
}
fix_radios() { ON="$(engine radios)"; }
closure() { engine closure > "$tmp/cl"; ON="$(sed -n "s/^ON$TAB//p" "$tmp/cl")"; msgs="$(sed -n "s/^MSG$TAB//p" "$tmp/cl")"; }
conflicts() { bad="$(engine conflicts)"; }
chosen_options() { engine options; }

# --- the values typed in (PREFIX, MYSQL_SOCK): "$tmp/vals", value TAB text -----------
: > "$tmp/vals"
val_get() { awk -F '\t' -v id="$1" '$1 == id { v = $2 } END { printf "%s", v }' "$tmp/vals"; }
val_set() {
    awk -F '\t' -v id="$1" '$1 != id' "$tmp/vals" > "$tmp/vals.n"
    printf '%s\t%s\n' "$1" "$2" >> "$tmp/vals.n"
    mv "$tmp/vals.n" "$tmp/vals"
}
val_known() { awk -F '\t' -v id="$1" '$1 == id { f = 1 } END { exit !f }' "$tmp/vals_def"; }
val_field() { awk -F '\t' -v id="$1" -v n="$2" '$1 == id { print $n; exit }' "$tmp/vals_def"; }
# a path as configure takes it: absolute, of letters, digits and . _ / + - (no
# spaces), without the slash at the end; empty only for a value that may be
# empty (the ones shown with an item); prints it, or fails
val_clean() {
    v="$2"
    while [ "${#v}" -gt 1 ] && [ "${v%/}" != "$v" ]; do v="${v%/}"; done
    case "$v" in
        '') [ "$(val_field "$1" 3)" != "-" ] || return 1 ;;
        /*) case "$v" in *[!A-Za-z0-9._/+-]*) return 1 ;; esac ;;
        *) return 1 ;;
    esac
    printf '%s' "$v"
}
# is the value used now: shown always, or one of its items is on
val_used() {
    w="$(val_field "$1" 3)"
    [ "$w" = "-" ] || [ "$(engine "active $w")" = 1 ]
}
# the configure options of the values: "top" (the ones shown always: PREFIX) or
# "rest" (the others, when one of their items is on), none for an empty value
val_options() {
    while IFS="$TAB" read -r vid _ when _ vargs _; do
        if [ "$1" = top ]; then [ "$when" = "-" ] || continue; else [ "$when" != "-" ] || continue; fi
        val_used "$vid" || continue
        v="$(val_get "$vid")"
        [ -n "$v" ] || continue
        for w in $vargs; do printf '%s\n' "$w" | sed "s|%V|$v|g; s|%S|$short|g"; done
    done < "$tmp/vals_def"
}
while IFS="$TAB" read -r vid vdef _; do
    val_set "$vid" "$(printf '%s' "$vdef" | sed "s/%S/$short/g")"
done < "$tmp/vals_def"

# OpenSSL of the base system (the one the build uses): major*100+minor, 0 unknown
ossl_ver() {
    h=/usr/include/openssl/opensslv.h
    if [ -f "$h" ]; then
        awk '{ sub(/^#[ \t]*define[ \t]+/, "#define ") }
             $2 == "OPENSSL_VERSION_MAJOR" { a = $3 } $2 == "OPENSSL_VERSION_MINOR" { b = $3 }
             $2 == "OPENSSL_VERSION_NUMBER" && a == "" { n = $3 }
             END { if (a != "") print a * 100 + b; else if (n ~ /^0x1/) print 101; else print 0 }' "$h"
    elif command -v openssl >/dev/null 2>&1; then
        openssl version 2>/dev/null | awk '{ split($2, p, "."); print p[1] * 100 + p[2]; exit }'
    else
        echo 0
    fi
}

# defaults of the data, then the rules decided here (OpenSSL 3, 3.2)
ov="$(ossl_ver)"
defaults() {
    ON=" "
    while IFS="$TAB" read -r _ _ _ id dflt _; do
        [ "$dflt" = 1 ] && set_on "$id"
    done < "$tmp/items"
    while IFS="$TAB" read -r id rule; do
        case "$rule" in
            ossl3) [ "$ov" -ge 300 ] ;;
            '!ossl3') [ "$ov" -lt 300 ] ;;
            ossl32) [ "$ov" -ge 302 ] ;;
            '!ossl32') [ "$ov" -lt 302 ] ;;
            *) false ;;
        esac && set_on "$id" || set_off "$id"
    done < "$tmp/dyn"
}
defaults
def_start="the defaults: CLI, OPcache, redis, memcached"
start="$def_start"

# config.installed.sh: its environment lines and its options, one per line, unquoted
if [ -f "$installed" ]; then
    awk -v env="$tmp/inst_env" -v opt="$tmp/inst_opts" -v q="'" '
        $0 == q "./configure" q " \\" { in_opts = 1; next }
        $0 == "\"$@\"" { in_opts = 0; next }
        { line = $0; sub(/ \\$/, "", line) }
        !in_opts && line ~ /^[A-Za-z_][A-Za-z0-9_]*=/ { print line > env; next }
        in_opts { sub("^" q, "", line); sub(q "$", "", line); gsub(q "\\\\" q q, q, line); print line > opt }
    ' "$installed"
    [ -f "$tmp/inst_env" ] || : > "$tmp/inst_env"
    [ -f "$tmp/inst_opts" ] || : > "$tmp/inst_opts"
fi

# The items the installed build has: an item is on when its first option is there
# (with its value, or by name when no other item of the screen has that option; of
# items that share an option name - --with-curl=bundled and =/usr/local - with no
# exact match the last one, the system library); an item with options that turn
# it off (CGI, IPV6, sessions of redis) is on unless one of them is there; without
# --disable-all the extensions PHP builds by itself are on unless disabled.
from_installed() {
    noall=1
    grep -qx -- '--disable-all' "$tmp/inst_opts" && noall=""
    awk -F '\t' -v opts="$tmp/inst_opts" -v defon="$tmp/defon" -v noall="$noall" '
        function name(o) { sub(/=.*/, "", o); return o }
        BEGIN {
            while ((getline o < opts) > 0) { have[o] = 1; hn[name(o)] = 1 }
            while ((getline e < defon) > 0) dflt[e] = 1
        }
        {
            n++; id[n] = $4; scr[n] = $3; off[n] = ($7 == "-" ? "" : $7)
            split($6, w, " "); first[n] = ($6 == "-" ? "" : w[1])
            if (first[n] != "") { g = scr[n] SUBSEP name(first[n]); users[g]++; last[g] = n }
        }
        END {
            for (i = 1; i <= n; i++) {
                if (first[i] == "") continue
                g = scr[i] SUBSEP name(first[i])
                if (first[i] in have) { st[i] = 1; exact[g] = 1 }
                else if ((name(first[i]) in hn) && users[g] == 1) st[i] = 1
                else st[i] = 0
            }
            for (g in users) if (users[g] > 1 && !(g in exact)) {
                split(g, p, SUBSEP)
                if (p[2] in hn) st[last[g]] = 1
            }
            for (i = 1; i <= n; i++) {
                if (off[i] != "") {
                    k = split(off[i], w, " "); dis = 0
                    for (j = 1; j <= k; j++) if (name(w[j]) in hn) dis = 1
                    st[i] = dis ? 0 : 1
                }
                if (noall && (id[i] in dflt) && !st[i]) {
                    x = tolower(id[i]); gsub(/_/, "-", x)
                    if (!(("--disable-" x) in hn) && !(("--without-" x) in hn)) st[i] = 1
                }
                if (i in st) print id[i] "\t" st[i]
            }
        }' "$tmp/items"
}

# the values the installed build has (--prefix=, --with-mysql-sock=): the first
# option of a value, when it is the value alone
if [ -z "$reset" ] && [ -f "$installed" ]; then
    while IFS="$TAB" read -r vid _ _ _ vargs _; do
        w="${vargs%% *}"
        [ "${w#*=}" = "%V" ] || continue
        v="$(sed -n "s|^${w%%=*}=||p" "$tmp/inst_opts" | tail -n 1)"
        [ -n "$v" ] && v="$(val_clean "$vid" "$v")" && val_set "$vid" "$v"
    done < "$tmp/vals_def"
fi
# a build in a directory of its own (/usr/local/php84, /usr/local/php5640) moves
# to /usr/local (the paths inside its old directory move along, compose)
moved=""
move_prefix() {
    case "$(val_get PREFIX)" in
        /usr/local/php[0-9]*) moved="$(val_get PREFIX)"; val_set PREFIX /usr/local ;;
    esac
}
move_prefix

if [ -z "$reset" ] && { [ -f "$db/php$short.options" ] || [ -n "$olddb" ]; }; then
    while IFS= read -r l; do
        case "$l" in
            OPTIONS_FILE_SET+=*) set_on "${l#OPTIONS_FILE_SET+=}" ;;
            OPTIONS_FILE_UNSET+=*) set_off "${l#OPTIONS_FILE_UNSET+=}" ;;
            VALUE_*=*)
                vid="${l#VALUE_}"; vid="${vid%%=*}"
                val_known "$vid" && v="$(val_clean "$vid" "${l#*=}")" && val_set "$vid" "$v" ;;
        esac
    done < "${olddb:-$db}/php$short.options"
    move_prefix
    start="the choices saved in ${olddb:-$db}/php$short.options"
elif [ -z "$reset" ] && [ -f "$installed" ]; then
    from_installed > "$tmp/inst_state"
    while IFS="$TAB" read -r id st; do
        if [ "$st" = 1 ]; then set_on "$id"; else set_off "$id"; fi
    done < "$tmp/inst_state"
    # options of the fork (built-in OPcache, no loading): a build made before them
    # names none of them and gets their defaults
    if [ -s "$tmp/newitems" ] && ! awk -F '\t' -v opts="$tmp/inst_opts" -v ni="$tmp/newitems" '
        function name(o) { sub(/=.*/, "", o); return o }
        BEGIN { while ((getline o < opts) > 0) hn[name(o)] = 1; while ((getline i < ni) > 0) nw[i] = 1 }
        ($4 in nw) {
            k = split(($6 == "-" ? "" : $6) " " ($7 == "-" ? "" : $7), w, " ")
            for (j = 1; j <= k; j++) if (name(w[j]) in hn) f = 1
        }
        END { exit !f }' "$tmp/items"; then
        while IFS="$TAB" read -r _ _ _ id dflt _; do
            grep -qx -- "$id" "$tmp/newitems" || continue
            if [ "$dflt" = 1 ]; then set_on "$id"; else set_off "$id"; fi
        done < "$tmp/items"
    fi
    # extensions without options of their own (CURL, READLINE, ARGON2 of 8.4):
    # on when one of their items is
    while IFS="$TAB" read -r _ _ scr id _ on _; do
        [ "$scr" = ext ] && [ "$on" = "-" ] || continue
        set_off "$id"
        case "$ON" in *" $id."*) set_on "$id" ;; esac
    done < "$tmp/items"
    start="what the build of $installed has"
fi

# one screen: 0 OK, 1 cancel. In a list with items that have screens of their own
# (marked --->: the libcurl of curl, the drivers of PDO) the button Options opens the
# screens of the item under the cursor at once (open_options); then the list comes
# back, with the cursor on that item. The dialog answers the button with the
# status of Help (2; 4 is ITEM_HELP of older dialogs): "HELP <item>", then the
# items that are on (--help-tags: the item, not its help; --help-status: the items).
show_screen() {
    local sid kind title kids focus res rc sel ftag fid fkid scr id tag desc help kid st
    sid="$1"
    kind="$(awk -F '\t' -v s="$sid" '$2 == s { print $3; exit }' "$tmp/screens")"
    title="$(awk -F '\t' -v s="$sid" '$2 == s { print $6; exit }' "$tmp/screens")"
    kids="$(awk -F '\t' -v s="$sid" '$1 == s && $6 == 1 { f = 1 } END { print f + 0 }' "$tmp/help")"
    focus=""
    while :; do
        set --
        while IFS="$TAB" read -r scr id tag desc help kid; do
            [ "$scr" = "$sid" ] || continue
            st=off; is_on "$id" && st=on
            [ "$kid" = 1 ] && desc="$desc --->"
            set -- "$@" "$tag" "$desc" "$st" "$help"
        done < "$tmp/help"
        [ $# -gt 0 ] || return 0
        [ -n "$focus" ] || focus="$1"
        if [ "$kind" = radio ]; then
            res="$(dlg --title "$title" --item-help --radiolist "Choose one. Start: $start" 0 0 0 "$@")" || return 1
        elif [ "$kids" = 1 ] && [ -n "$opt_button" ]; then
            res="$(dlg --title "$title" --item-help --separate-output --default-item "$focus" \
                --help-button --help-label Options --help-status --help-tags --checklist \
                "Space turns an item on or off. Options: the screen of the item under the cursor (an item marked --->). Start: $start" \
                0 0 0 "$@")"
            rc=$?
            case "$rc" in
                0) ;;
                2|4)
                    set -- $(printf '%s\n' "${res#HELP }" | tr -d "\"'")
                    ftag="${1:-}"
                    [ $# -gt 0 ] && shift
                    sel=" $* "
                    fid="" fkid=0
                    while IFS="$TAB" read -r scr id tag desc help kid; do
                        [ "$scr" = "$sid" ] || continue
                        case "$sel" in *" $tag "*) set_on "$id" ;; *) set_off "$id" ;; esac
                        [ "$tag" = "$ftag" ] && fid="$id" fkid="$kid"
                    done < "$tmp/help"
                    [ -n "$ftag" ] && focus="$ftag"
                    if [ "$fkid" = 1 ]; then
                        open_options "$fid"
                    elif [ -n "$fid" ]; then
                        dlg --title "$ftag" --msgbox "$ftag has no options of its own: the items marked ---> have." 0 0
                    fi
                    continue ;;
                *) return 1 ;;
            esac
        else
            res="$(dlg --title "$title" --item-help --separate-output --checklist \
                "Space turns an item on or off. Start: $start" 0 0 0 "$@")" || return 1
        fi
        sel=" $(printf '%s' "$res" | tr -d '"' | tr '\n' ' ') "
        while IFS="$TAB" read -r scr id tag desc help kid; do
            [ "$scr" = "$sid" ] || continue
            case "$sel" in *" $tag "*) set_on "$id" ;; *) set_off "$id" ;; esac
        done < "$tmp/help"
        fix_radios
        closure
        conflicts
        if [ -n "$bad" ]; then
            dlg --title "Not together" --msgbox "$bad

Turn one of them off." 0 0
            continue
        fi
        [ -z "$msgs" ] || dlg --title "Turned on as well" --msgbox "$msgs" 0 0
        return 0
    done
}

# the screens of an item at once (the button Options of a list): the item is
# turned on for them, Cancel puts back the choices of before; the screens shown
# here are not shown again right after the list (visited)
visited=" "
open_options() {
    local oid saved s shown
    oid="$1"
    saved="$ON"
    set_on "$oid"
    fix_radios
    conflicts
    if [ -n "$bad" ]; then
        ON="$saved"
        dlg --title "Not together" --msgbox "$bad

Turn one of them off first." 0 0
        return 0
    fi
    shown=""
    for s in $(awk -F '\t' -v p="$oid" '$4 == p { print $2 }' "$tmp/screens"); do
        [ "$(engine "visible $s")" = 1 ] || continue
        show_screen "$s" || { ON="$saved"; return 0; }
        visited="$visited$s "
        shown=1
    done
    [ -n "$shown" ] || ON="$saved"
    return 0
}

# make.conf: the -march of this server (CPUTYPE, else -march= of CFLAGS)
mc_get() {
    [ -r "$mk_conf" ] || return 0
    awk -v v="$1" '{ sub(/#.*/, "") }
        $0 ~ "^[ \t]*" v "[ \t]*[?:]?=" { s = $0; sub("^[ \t]*" v "[ \t]*[?:]?=[ \t]*", "", s); val = s }
        END { sub(/[ \t]+$/, "", val); print val }' "$mk_conf"
}
mc_march() {
    t="$(mc_get CPUTYPE)"
    [ -n "$t" ] || t="$(mc_get CFLAGS | tr -s ' \t' '\n\n' | sed -n 's/^-march=//p' | tail -n 1)"
    printf '%s' "$t"
}

# the script: the base (config.installed.sh, else our base build) and the choices
compose() {
    : > "$tmp/opts"
    if [ -f "$installed" ]; then
        cp "$tmp/inst_env" "$tmp/env"
        # its options the menu does not decide; the ones with a path inside its
        # install directory move to the new one (php.ini paths): bin and sbin to
        # those of the tree, man to share/man, the others (etc, lib, share...) to
        # the directories of this version in the tree (etc/phpXY)
        old="$(sed -n 's/^--prefix=//p' "$tmp/inst_opts" | tail -n 1)"
        awk -v owned="$tmp/owned" -v old="$old" -v new="$(val_get PREFIX)" -v s="$short" '
            BEGIN { while ((getline o < owned) > 0) own[o] = 1 }
            function moved(v,   t, c, r) {
                t = substr(v, length(old) + 1)
                if (t == "") return new
                c = substr(t, 2); r = ""
                if (index(c, "/")) { r = substr(c, index(c, "/")); c = substr(c, 1, index(c, "/") - 1) }
                if (c == "bin" || c == "sbin") return new "/" c r
                if (c == "man") return new "/share/man" r
                return new "/" c "/php" s r
            }
            { n = $0; sub(/=.*/, "", n) }
            n in own { next }
            old != "" && new != "" && old != new && index($0, "=") {
                v = substr($0, index($0, "=") + 1)
                if (v == old || substr(v, 1, length(old) + 1) == old "/") $0 = n "=" moved(v)
            }
            { print }' "$tmp/inst_opts" > "$tmp/opts"
        base="the other options and the environment of $installed"
    else
        m="$(mc_march)"
        cf="-O3 -pipe${m:+ -march=$m} -fstack-protector-strong -fno-strict-aliasing"
        printf "CFLAGS='%s'\nCXXFLAGS='%s'\nLIBS='-lpthread'\n" "$cf" "$cf" > "$tmp/env"
        printf '%s\n' "--build=$(uname -p)-srcbld-$(uname -s | tr 'A-Z' 'a-z')$(uname -r | sed 's/[-(].*//')" \
            "--with-layout=GNU" > "$tmp/opts"
        base="our base build (CFLAGS with the -march of $mk_conf)"
    fi
    # the install directory (and the man pages in it) after --build
    val_options top > "$tmp/vtop"
    { grep -- '^--build=' "$tmp/opts"; cat "$tmp/vtop"; grep -v -- '^--build=' "$tmp/opts"; } > "$tmp/opts.b"
    mv "$tmp/opts.b" "$tmp/opts"
    # our base, also when the installed build lacked it (8.5 builds OPcache in always:
    # no --enable-opcache)
    ob_=--enable-opcache
    case "$branch" in 5.6|7.4|8.[0-4]) ;; *) ob_="" ;; esac
    for o in --disable-all $ob_; do grep -qx -- "$o" "$tmp/opts" || echo "$o" >> "$tmp/opts"; done
    case "$branch" in
        7.4|8.1|8.2) grep -q -- '^--with\(out\)\{0,1\}-valgrind' "$tmp/opts" || echo --without-valgrind >> "$tmp/opts" ;;
    esac
    chosen_options >> "$tmp/opts"
    val_options rest >> "$tmp/opts"
    awk '!seen[$0]++' "$tmp/opts" > "$tmp/opts.u"
    # with the static libraries of azbsd installed (the static tree $AZS): the
    # options and the environment of a build against them (tools/config-check.sh
    # --deps-rewrite, PHPDEPS the static tree)
    deps_note=""
    if [ -f "$AZ/share/doc/azbsd/VERSIONS" ] && [ -x "$AZS/bin/pkg-config" ]; then
        if cc_script="$(config_check)"; then
            deps_note="$(PHPDEPS="$AZS" DEPS_PHP_MAJOR="${branch%%.*}" sh "$cc_script" --deps-rewrite "$tmp/opts.u" "$tmp/env" 2>&1)" ||
                deps_note="the rewrite for $AZS failed: $deps_note"
        else
            deps_note="no tools/config-check.sh for the static libraries of $AZS: the build takes those of /usr/local/lib"
        fi
    elif [ -f "$AZ/share/doc/azbsd/VERSIONS" ]; then
        deps_note="azbsd without its static tree ($AZS/bin/pkg-config): the build takes the libraries of /usr/local/lib"
    elif [ -x /usr/local/azsupport/static/bin/pkg-config ]; then
        deps_note="the static tree of the package azsupport of before 13.12.2026 (/usr/local/azsupport/static) is not taken: that of the package azbsd is ($AZS; pkg install -r azbsd azbsd); the build takes the libraries of /usr/local/lib"
    fi
    {
        echo "#!/bin/sh"
        echo "# Written by azbsd-ports.sh $AZBSD_PORTS_VERSION on $(date '+%d.%m.%Y %H:%M'): PHP $branch, the choices of the menu"
        echo "# ($db/php$short.options) on $base."
        [ -n "$moved" ] && echo "# The build was in $moved; it goes to $(val_get PREFIX) now."
        [ -n "$deps_note" ] && printf '%s\n' "$deps_note" | fold -s -w 78 | sed 's/^/# /'
        echo "# Run from inside the new PHP source tree: sh $out"
        pecl_lines pre
        echo
        sed 's/$/ \\/' "$tmp/env"
        echo "'./configure' \\"
        sed "s/'/'\\\\''/g; s/^/'/; s/\$/' \\\\/" "$tmp/opts.u"
        echo '"$@"'
        pecl_lines post
    } > "$tmp/script"
}
# the lines of the script around ./configure for the PECL extensions (pecl.sh), as those
# of the config.installed.sh of tools/config-check.sh
pecl_re="^'?--(enable-(redis|memcached|memcache|igbinary|swoole|openswoole|excimer)|with-(imagick|gmagick|mcrypt|ssh2|gearman))(=|'| |\\\$)"
pecl_lines() {
    case "$1" in
    pre)
        echo "# The PECL extensions are not in the tarball: with their options (here or as arguments)"
        echo "# pecl.sh, next to this script, fetches them from azsupport/ports into ext/ and runs"
        echo "# ./buildconf (autoconf needed then), and checks after ./configure that they are built in."
        printf '%s\n' "if printf '%s\\n' \"\$@\" | cat \"\$0\" - | grep -q -E \"$pecl_re\"; then sh \"\$(dirname \"\$0\")/pecl.sh\" prepare \"\$0\" \"\$@\" || exit 1; fi" ;;
    post)
        echo '[ $? = 0 ] || exit 1'
        printf '%s\n' "if printf '%s\\n' \"\$@\" | cat \"\$0\" - | grep -q -E \"$pecl_re\"; then sh \"\$(dirname \"\$0\")/pecl.sh\" check \"\$0\" \"\$@\" || exit 1; fi" ;;
    esac
}
# pecl_place <dir>: tools/pecl.sh into <dir> (next to the script): that next to this
# script, else that of the release azbsd-ports (this copy with its version), else
# that of master of the fork
pecl_place() {
    _d="$(cd "$(dirname "$0")" 2>/dev/null && pwd)"
    [ "$_d/pecl.sh" -ef "$1/pecl.sh" ] 2>/dev/null && return 0
    if [ -f "$_d/pecl.sh" ]; then cp "$_d/pecl.sh" "$1/pecl.sh" && return 0; fi
    _u="https://raw.githubusercontent.com/azsupport/php-src/master/tools/pecl.sh"
    case "$AZBSD_PORTS_COMMIT" in ""|*+changed) ;; *) [ -n "$AZBSD_PORTS_REV" ] && _u="$AZBSD_URL/releases/download/azbsd-ports/pecl.sh" ;; esac
    if fetch -q -o "$1/pecl.sh.new" "$_u" 2>/dev/null; then mv "$1/pecl.sh.new" "$1/pecl.sh"; return 0; fi
    rm -f "$1/pecl.sh.new"
    [ -f "$1/pecl.sh" ] && { say "cannot fetch $_u: the pecl.sh there before is used" >&2; return 0; }
    say "cannot fetch $_u: a build with PECL extensions stops until pecl.sh is next to $out" >&2
    return 1
}
# config_check: tools/config-check.sh next to this script, else that of the fork
# (fetched into $work at each run: with the copy of the release azbsd-ports the one of
# that release, else that of master), for the rewrite of the options for the
# static tree /usr/local/azbsd/static
config_check() {
    _d="$(cd "$(dirname "$0")" 2>/dev/null && pwd)"
    if [ -f "$_d/config-check.sh" ]; then echo "$_d/config-check.sh"; return 0; fi
    _u="https://raw.githubusercontent.com/azsupport/php-src/master/tools/config-check.sh"
    case "$AZBSD_PORTS_COMMIT" in ""|*+changed) ;; *) [ -n "$AZBSD_PORTS_REV" ] && _u="$AZBSD_URL/releases/download/azbsd-ports/config-check.sh" ;; esac
    mkdir -p "$work" || return 1
    if fetch -q -o "$work/config-check.sh.new" "$_u" 2>/dev/null; then
        mv "$work/config-check.sh.new" "$work/config-check.sh"
    elif [ -f "$work/config-check.sh" ]; then
        say "cannot fetch $_u: the config-check.sh fetched before is used" >&2
    else
        return 1
    fi
    echo "$work/config-check.sh"
}
write_config() {
    compose
    cp "$tmp/script" "$out" || die "cannot write $out"
    chmod +x "$out" 2>/dev/null || true
    pecl_place "$(cd "$(dirname "$out")" && pwd)" || true
}

save_choices() {
    mkdir -p "$db" 2>/dev/null || { echo "azbsd-ports: cannot create $db, choices not saved" >&2; return 0; }
    {
        echo "# Options of PHP $branch for azbsd-ports.sh, written $(date '+%d.%m.%Y %H:%M')"
        echo "_OPTIONS_READ=php$short"
        while IFS="$TAB" read -r _ _ _ id _; do
            if is_on "$id"; then echo "OPTIONS_FILE_SET+=$id"; else echo "OPTIONS_FILE_UNSET+=$id"; fi
        done < "$tmp/items"
        while IFS="$TAB" read -r vid _; do echo "VALUE_$vid=$(val_get "$vid")"; done < "$tmp/vals_def"
    } > "$db/php$short.options" 2>/dev/null || echo "azbsd-ports: cannot write $db/php$short.options" >&2
}

# packages the chosen items name in their help ("package foo")
packages() { engine packages | sort | tr '\n' ' ' | sed 's/ *$//'; }

report() {
    n="$(awk 'END { print NR }' "$tmp/opts.u")"
    echo "azbsd-ports.sh $AZBSD_PORTS_VERSION, $AZBSD_PORTS_SITES"
    echo "azbsd-ports: wrote $out (PHP $branch, $n options), choices in $db/php$short.options"
    [ -n "$moved" ] && echo "the build was in $moved; it goes to $(val_get PREFIX) now (programs with the version at the end: bin/php$short, sbin/php-fpm$short)"
    p="$(packages)"
    [ -n "$p" ] && echo "packages the choices name: $p"
    [ -n "$deps_note" ] && echo "$deps_note"
    [ -n "$build" ] || echo "next, in the PHP $branch source tree: sh $out && make && make install; or the package: sh azbsd-ports.sh --batch --build"
}

# an item on; in a radio screen it replaces the one that was on; the item its
# screen belongs to goes on too (+PDO_MYSQL turns on PDO, +REDIS.LZ4 REDIS)
item_on() {
    local scr o ipar
    scr="$(awk -F '\t' -v id="$1" '$4 == id { print $3; exit }' "$tmp/items")"
    if [ "$(awk -F '\t' -v s="$scr" '$2 == s { print $3; exit }' "$tmp/screens")" = radio ]; then
        for o in $(awk -F '\t' -v s="$scr" '$3 == s { print $4 }' "$tmp/items"); do set_off "$o"; done
    fi
    set_on "$1"
    ipar="$(awk -F '\t' -v s="$scr" '$2 == s { print $4; exit }' "$tmp/screens")"
    if [ -n "$ipar" ] && [ "$ipar" != "-" ] && ! is_on "$ipar"; then item_on "$ipar"; fi
    return 0
}

# --- building the package phpXY-static here -----------------------------------------
# confirm <question>: yes or no (a dialog; in --batch: yes)
confirm() {
    [ -n "$batch" ] && return 0
    dlg --title "azbsd-ports" --yesno "$1" 0 0
}

# build_here: the libraries from the repository azbsd, the source (this tree, or the
# release of the branch), configure with the script just written, make, make
# install into a stage, the package phpXY-static; then installed when asked
# (--install, or the dialog)
build_here() {
    [ "$(id -u)" = 0 ] || die "building the package needs root (pkg, a stage for make install)"
    need="azbsd"
    # imagemagick7 of the repository azbsd, ImageMagick7 in one of before the names in lower case
    im7_=imagemagick7
    [ -n "$(pkg rquery -r azbsd '%n' imagemagick7 2>/dev/null)" ] || im7_=ImageMagick7
    is_on IMAGICK && need="$need $im7_"
    # the bundled curl: the Public Suffix List its libpsl reads at run time (none built in)
    is_on CURL.BUNDLED && need="$need public_suffix_list"
    missing=""
    # azbsd (with the curl of PHP; its static tree $AZS) and imagemagick7 of the
    # repository azbsd (ImageMagick7 before 17.12.2026; its static libraries and
    # static/bin/MagickWand-config are in $AZS); the package curl is not needed.
    for d in $need; do
        if [ "$d" = azbsd ] || [ "$d" = public_suffix_list ]; then
            pkg info -e "$d" || missing="$missing $d"
        elif [ ! -f "$AZ/share/doc/azbsd/VERSIONS" ]; then missing="$missing $d"
        else
            [ -e "$AZS/bin/MagickWand-config" ] || missing="$missing $d"
        fi
    done
    if [ -n "$missing" ]; then
        repo_migrate || true
        [ -f "$AZBSD_REPO_CONF" ] || die "PHP needs$missing and there is no repository azbsd: sh azbsd-ports.sh --repo writes $AZBSD_REPO_CONF"
        confirm "PHP $branch is built against the static libraries of $AZS: install$missing from the repository azbsd?" ||
            die "not built"
        pkg install -y -r azbsd $missing || die "pkg install$missing failed"
    fi
    # the script again: with the static libraries of $AZS now
    write_config
    case "$out" in /*) out_abs="$out" ;; *) out_abs="$(pwd)/$out" ;; esac
    if [ -f main/php_version.h ]; then src="$(pwd)"; else src="$(fetch_source)" || die "no source of PHP $branch"; fi
    mkdir -p "$work" || die "cannot create $work"
    log="$work/build-php$short.log"
    say "building PHP $branch in $src (log: $log)"
    if ! (cd "$src" && sh "$out_abs" && make -j"$(sysctl -n hw.ncpu 2>/dev/null || echo 2)") > "$log" 2>&1; then
        tail -n 30 "$log"; die "the build failed (log: $log)"
    fi
    # the PECL extensions the script asks for, in the CLI built (php -m)
    if [ -x "$src/sapi/cli/php" ] && [ -f "$(dirname "$out_abs")/pecl.sh" ] &&
        ! (cd "$src" && sh "$(dirname "$out_abs")/pecl.sh" check-php sapi/cli/php "$out_abs") >> "$log" 2>&1; then
        tail -n 5 "$log"; die "the PHP built lacks a PECL extension of the choices (log: $log)"
    fi
    st="$work/stage-php$short"
    rm -rf "$st"
    if ! (cd "$src" && make install INSTALL_ROOT="$st") >> "$log" 2>&1; then
        tail -n 30 "$log"; die "make install into $st failed (log: $log)"
    fi
    package_php "$src" "$st" || die "the package could not be made (log: $log)"
    say "package: $pkgfile"
    pp="$php_prefix"
    if [ -n "$batch" ]; then
        [ -n "$install" ] || return 0
    else
        confirm "Install ${pkgfile##*/} into the system now (pkg add)?" || { say "not installed: pkg add $pkgfile"; return 0; }
        command -v clear >/dev/null 2>&1 && clear
    fi
    pkg add "$pkgfile" || die "pkg add $pkgfile failed"
    say "installed php$short-static:"
    [ -x "$pp/bin/php$short" ] && "$pp/bin/php$short" -v | head -n 1
    [ -f "/usr/local/etc/rc.d/php_fpm$short" ] &&
        say "php-fpm: sysrc php_fpm${short}_enable=YES && service php_fpm$short start (pool: $pp/etc/php$short/php-fpm.d/www.conf, /var/run/php-fpm$short.sock)"
    [ -f "/usr/local/etc/apache24/modules.d/280_mod_php$short.conf.sample" ] &&
        say "Apache module: /usr/local/etc/apache24/modules.d/280_mod_php$short.conf.sample (copy it to the modules.d of the instance that loads it)"
    [ -n "$moved" ] && say "this build was in $moved: copy its php.ini (and php-fpm.conf, the pools) into $pp/etc/php$short/, then point the rc.d scripts, cron and the sites at $pp/bin/php$short and $pp/sbin/php-fpm$short (README: moving a build to the packages)"
    return 0
}

# --- templates: a set of choices to start from -------------------------------------------
tpl_known() { awk -F '\t' -v t="$1" '$1 == t { f = 1 } END { exit !f }' "$tmp/tpls"; }
tpl_field() { awk -F '\t' -v t="$1" -v n="$2" '$1 == t { print $n; exit }' "$tmp/tpls"; }
# the defaults, the items of the template on or off, then what they need
apply_template() {
    defaults
    while IFS="$TAB" read -r t id st; do
        [ "$t" = "$1" ] || continue
        if [ "$st" = 1 ]; then item_on "$id"; else set_off "$id"; fi
    done < "$tmp/tpl_items"
    fix_radios
    closure
    start="the template $1 ($(tpl_field "$1" 2))"
}
# where the screens start: what there is ($1 says what), the defaults or a
# template; 0 OK, 1 cancel
start_menu() {
    [ -s "$tmp/tpls" ] || return 0
    set -- KEEP "$1" "$start"
    [ "$start" = "$def_start" ] || set -- "$@" DEFAULTS "The defaults" "$def_start"
    while IFS="$TAB" read -r t title desc; do set -- "$@" "$t" "$title" "$desc"; done < "$tmp/tpls"
    c="$(dlg --title "PHP $branch: start from" --item-help --default-item KEEP --menu \
        "What the screens start with. Every choice can still be changed there." 0 0 0 "$@")" || return 1
    case "$c" in
        KEEP) ;;
        DEFAULTS) defaults; fix_radios; start="$def_start" ;;
        *)
            apply_template "$c"
            [ -z "$msgs" ] || dlg --title "Turned on as well" --msgbox "$msgs" 0 0 ;;
    esac
    return 0
}

engine help > "$tmp/help"
fix_radios
if [ -n "$template" ]; then
    tpl_known "$template" || die "PHP $branch has no template $template (sh azbsd-ports.sh $branch --list)"
    apply_template "$template"
fi
if [ -n "$list" ]; then
    closure
    echo "PHP $branch, start: $start"
    engine list
    while IFS="$TAB" read -r vid _ when desc _; do
        u=""
        val_used "$vid" || u=" (not used: needs one of $when)"
        printf '%-10s %-20s %s%s\n' value "$vid" "$(val_get "$vid")" "$u"
    done < "$tmp/vals_def"
    while IFS="$TAB" read -r t title desc; do
        printf '%-10s %-20s %s\n' template "$t" "$title: $desc"
    done < "$tmp/tpls"
    exit 0
fi

if [ -n "$batch" ]; then
    while IFS= read -r c; do
        [ -n "$c" ] || continue
        vid="${c%%=*}"
        val_known "$vid" || die "PHP $branch has no value $vid (sh azbsd-ports.sh $branch --list)"
        v="$(val_clean "$vid" "${c#*=}")" || die "$vid: not a path for configure: ${c#*=}"
        val_set "$vid" "$v"
    done <<EOF
$values
EOF
    for c in $changes; do
        id="${c#?}"
        scr="$(awk -F '\t' -v id="$id" '$4 == id { print $3; exit }' "$tmp/items")"
        [ -n "$scr" ] || die "PHP $branch has no item $id (sh azbsd-ports.sh $branch --list)"
        case "$c" in
            +*) item_on "$id" ;;
            -*) set_off "$id" ;;
        esac
    done
    fix_radios
    closure
    [ -n "$msgs" ] && printf '%s\n' "$msgs" | sed 's/^/azbsd-ports: /' >&2
    conflicts
    if [ -n "$bad" ]; then printf '%s\n' "$bad" | sed 's/^/azbsd-ports: /' >&2; exit 1; fi
    write_config
    save_choices
    report
    [ -z "$build" ] || build_here
    exit 0
fi

# the screens in order, then a menu to go back to any of them; a screen of
# options shows when its extension is on (and its show-if holds), decided again
# before each one, since the screen before can change it; "rest": not the ones
# the button Options of the list has shown already
sub_screens() {
    local sid
    awk -F '\t' '$4 != "-" { print $2 }' "$tmp/screens" > "$tmp/subs"
    while IFS= read -r sid; do
        if [ "${1:-}" = rest ]; then
            case "$visited" in *" $sid "*) continue ;; esac
        fi
        [ "$(engine "visible $sid")" = 1 ] || continue
        show_screen "$sid" < /dev/tty || return 1
    done < "$tmp/subs"
}
# a value in an input box; Cancel keeps it as it was
edit_value() {
    vid="$1"
    v="$(val_get "$vid")"
    while :; do
        nv="$(dlg --title "$(val_field "$vid" 4)" --inputbox "$(val_field "$vid" 6)" 0 72 "$v")" || return 0
        if c="$(val_clean "$vid" "$nv")"; then val_set "$vid" "$c"; return 0; fi
        dlg --title "$(val_field "$vid" 4)" --msgbox "Not a path for configure: $nv

An absolute path of letters, digits and . _ / + - (no spaces)." 0 0
        v="$nv"
    done
}

if [ -z "$template" ]; then
    start_menu "$start" || { echo "azbsd-ports: cancelled, nothing written" >&2; exit 1; }
fi
show_screen core && show_screen ext && sub_screens rest || { echo "azbsd-ports: cancelled, nothing written" >&2; exit 1; }
while :; do
    if [ -n "${AZBSD_PORTS_CHOOSE:-}" ]; then
        set -- SAVE "Save the choices: OK in the list of packages builds php$short with them"
    else
        set -- WRITE "Write ${out##*/} and save the choices" \
            BUILD "Write it, build the package php$short here, install it"
    fi
    set -- "$@" \
        CORE "Build options" \
        EXT "Extensions" \
        OPTIONS "Options of the extensions"
    while IFS="$TAB" read -r vid _ _ desc _; do
        val_used "$vid" || continue
        v="$(val_get "$vid")"
        set -- "$@" "$vid" "$desc: ${v:-none}"
    done < "$tmp/vals_def"
    [ -s "$tmp/tpls" ] && set -- "$@" TEMPLATES "Start again from a template or the defaults"
    if [ -n "${AZBSD_PORTS_CHOOSE:-}" ]; then
        set -- "$@" SHOW "Show the configure script of the choices" QUIT "Back to the list of packages without saving"
    else
        set -- "$@" SHOW "Show the script it writes" QUIT "Quit without writing"
    fi
    dflt=WRITE; [ -n "${AZBSD_PORTS_CHOOSE:-}" ] && dflt=SAVE
    choice="$(dlg --title "PHP $branch" --default-item "$dflt" --menu \
        "Write the configure script, go back to a screen, or change a path (choices: $db/php$short.options)" 0 0 0 "$@")" || choice=QUIT
    case "$choice" in
        SAVE)
            fix_radios
            closure
            conflicts
            if [ -n "$bad" ]; then dlg --title "Not together" --msgbox "$bad" 0 0; continue; fi
            save_choices
            exit 0 ;;
        WRITE)
            fix_radios
            closure
            conflicts
            if [ -n "$bad" ]; then dlg --title "Not together" --msgbox "$bad" 0 0; continue; fi
            write_config
            save_choices
            command -v clear >/dev/null 2>&1 && clear
            report
            exit 0 ;;
        BUILD)
            fix_radios
            closure
            conflicts
            if [ -n "$bad" ]; then dlg --title "Not together" --msgbox "$bad" 0 0; continue; fi
            build=1
            write_config
            save_choices
            command -v clear >/dev/null 2>&1 && clear
            report
            build_here
            exit 0 ;;
        CORE) show_screen core ;;
        EXT) show_screen ext ;;
        OPTIONS) sub_screens ;;
        TEMPLATES) start_menu "the choices made so far" ;;
        SHOW) compose; dlg --title "$out" --textbox "$tmp/script" 0 0 ;;
        QUIT) command -v clear >/dev/null 2>&1 && clear; echo "azbsd-ports: nothing written" >&2; exit 1 ;;
        *) val_known "$choice" && edit_value "$choice" ;;
    esac
done
