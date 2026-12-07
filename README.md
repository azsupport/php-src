<!-- freebsd-notes:start -->
> [!IMPORTANT]
> **This is `azsupport/php-src`, branch `freebsd/8.6`: not an official PHP release.**
>
> Official PHP 8.6.0 release ([php/php-src](https://github.com/php/php-src), tag `php-8.6.0`) plus a few FreeBSD ports patches, for building PHP by hand on FreeBSD.
>
> | | |
> |---|---|
> | Upstream | [php/php-src `php-8.6.0`](https://github.com/php/php-src/tree/php-8.6.0) @ `8aaada3f9605` |
> | PHP version | 8.6.0 (`phpversion()` unchanged); `php -v` adds `(fork: 261207-fbsd-8aaada3f)` |
> | FreeBSD patches | from freebsd-ports `lang/php86` @ `f6b7c9879f09`: applied and not applied, below |
> | Ready-to-build tarball | [freebsd-8.6-latest](https://github.com/azsupport/php-src/releases/tag/freebsd-8.6-latest): `configure` and parsers are pre-generated, no autoconf/bison/re2c needed |
> | Updated | 07.12.2026 (UTC), automatically by [tools/sync.sh](https://github.com/azsupport/php-src/blob/HEAD/tools/sync.sh) |
>
> **FreeBSD ports patches** from freebsd-ports [`lang/php86` @ `f6b7c9879f09`](https://github.com/freebsd/freebsd-ports/tree/f6b7c9879f09/lang/php86/files):
>
> **Applied** (commit "Apply curated FreeBSD ports patches"):
>
> - `patch-TSRM_TSRM.c` (`TSRM/TSRM.c`): Do not use the Linux aarch64 TLS assembly on FreeBSD (no effect on amd64).
> - `patch-build_Makefile.global` (`build/Makefile.global`): 'make test' does not stop when the egrep that copies the loaded php.ini and the scanned .ini files into tmp-php.ini finds nothing (an empty php.ini, a scan directory without .ini files): BSD make runs the recipe with sh -e.
> - `patch-ext_pcre_php__pcre.h` (`ext/pcre/php_pcre.h`): With --with-external-pcre, include the system <pcre2.h> as the port does; no effect with the bundled PCRE.
> - `patch-sapi_fpm_www.conf.in` (`sapi/fpm/www.conf.in`): Document that IPv4-mapped addresses are disabled by default on FreeBSD.
>
> **Not applied:**
>
> - `patch-configure.ac`: ports build layout: makes php_config.h include ext/php_config.h, which only the port's Makefile creates (a hand build fails without it), drops the configure pthreads check and sets the ports' PEAR include_path
> - `php_session.h`: the full source tree has its own ext/session/php_session.h; the port's copy only serves building ext/soap as a separate package without the session sources
> - `php_fpm.in`: the rc.d script of the port, not a source patch; your own rc.d scripts stay in use
>
> **Build compatibility patches by azsupport** (commit "Apply build compatibility patches"):
>
> - `compat-apache-module-name.patch`: make install puts the Apache module into the modules directory of Apache as libphp86.so instead of libphp.so (every branch of this fork: libphpXY.so), so that the builds of several PHP versions do not overwrite each other. httpd.conf is not changed: the install names the LoadModule line it needs. (azsupport)
> - `compat-opcache-ioncube-stream.patch`: OPcache takes the time of a file whose zend_stream holds no php_stream (the ionCube Loader gives the file one of its own, phar one over its archive) by its path, as for a file name: zend_get_file_handle_timestamp() read the handle as a php_stream and called a stat function of whatever lay there, and php -l of a file encoded by ionCube died of SIGBUS with the ionCube Loader loaded (8.1 and 8.4, 21.11.2026). PHP 8.5 and later build OPcache in, so the fix is here for every SAPI (for 8.4 it is in the port www/php84-opcache of azsupport/ports). php-src 8.6.0 and master have the same code; in 8.6 the reader of a PHP stream is php_stream_read(), which 8.6 made the function in the place of _php_stream_read(). (azsupport (files/patch-ZendAccelerator.c of www/php84-opcache of azsupport/ports))
>
> **Bundled PECL extensions** (commit "Bundle PECL extensions"), built only when enabled with their option:
>
> - redis 6.3.0 ([phpredis/phpredis @ `df4fab2de7fc`](https://github.com/phpredis/phpredis/tree/df4fab2de7fc327c54c94a13af2b9542e4fbd720)): `--enable-redis`; patch `redis-6.3.0-8.6.patch`: For PHP 8.6 (this file, for 8.6 alone), which phpredis 6.3.0 does not support (6.4.0 will; 6.4.0RC3 is of 06.12.2026): the session handler takes session.save_path as the zend_string 8.6 passes, and common.h defines for 8.6 the aliases and macros it removed that 6.3.0 still uses (XtOffsetOf, zval_dtor, zval_is_true, INI_INT, INI_STR, EMPTY_SWITCH_DEFAULT_CASE, WRONG_PARAM_COUNT, php_hash_bin2hex) by what they stood for (UPGRADING.INTERNALS of 8.6), where phpredis 6.4 calls that directly.
> - memcached 3.4.0 ([php-memcached-dev/php-memcached @ `ce37962769fc`](https://github.com/php-memcached-dev/php-memcached/tree/ce37962769fc7b25f9905c4b23fa53df92447a32)): `--enable-memcached --with-libmemcached-dir=/usr/local --disable-memcached-sasl` (package `libmemcached`); patch `memcached-3.4.0-8.6.patch`: For PHP 8.6 (this file, for 8.6 alone), which php-memcached 3.4.0 does not support: offsetof() for the removed XtOffsetOf(), zval_ptr_dtor_nogc() for the removed zval_dtor(), and the session handler takes session.save_path as the zend_string 8.6 passes.
> - memcache 8.6 ([websupport-sk/pecl-memcache @ `56bef9e138da`](https://github.com/websupport-sk/pecl-memcache/tree/56bef9e138dacc4e3cc49a06e6ce33e35d277c1b)): `--enable-memcache`; patch `memcache-8.6.patch`: Build inside php-src as ext/memcache (bundled by this fork), not only with phpize: config9.m4 looked for its src/ sources under abs_srcdir, which is the PHP tree there, and its PHP version test could not find php_version.h, so configure stopped ("checking PHP version... unknown"); main/internal_functions.c needs ext/memcache/php_memcache.h for phpext_memcache_ptr. config9.m4 now uses PHP_EXT_SRCDIR(memcache), the extension directory in both cases, adds main/ for the version test, and a top-level php_memcache.h includes src/php_memcache.h.
> - imagick 3.8.1 ([Imagick/imagick @ `70087bab33ea`](https://github.com/Imagick/imagick/tree/70087bab33eab913e99ac77d64d04d1a2fd0b7b0)): `--with-imagick=/usr/local` (package `ImageMagick7` or `ImageMagick7-nox11`; not together with gmagick); patch `imagick-3.8.1-8.6.patch`: Build inside php-src as ext/imagick (bundled by this fork): buildconf runs in the top of the PHP tree, where m4_include of imagemagick.m4 finds no file, so config.m4 now includes ext/imagick/imagemagick.m4; and set the version that PECL packaging fills in ("@PACKAGE_VERSION@" in the git sources) to 3.8.1, for phpversion('imagick'). For PHP 8.6 (this file, for 8.6 alone; imagick-3.8.1.patch for the other versions): offsetof() for XtOffsetOf(), which 8.6 removed.
> - gmagick 2.0.6RC1 ([vitoc/gmagick @ `2936e731e964`](https://github.com/vitoc/gmagick/tree/2936e731e964719d84995a1e64722de5c5c0ee48)): `--with-gmagick=/usr/local` (package `GraphicsMagick`; not together with imagick); patch `gmagick-2.0.6RC1-8.6.patch`: Build inside php-src as ext/gmagick (bundled by this fork): configure stops when --with-imagick is given too. GraphicsMagick and ImageMagick have the same MagickWand function names, so built into one PHP, gmagick and imagick would call each other's library. Also the generated arginfo of thresholdimage() and negateimage(): the default of $channel is Gmagick::CHANNEL_DEFAULT, not the undefined global constant CHANNEL_DEFAULT (ReflectionParameter::getDefaultValue() threw "Undefined constant"; the stub was corrected upstream in 0f96aa3, its arginfo was not). For PHP 8.5 and 8.6 (gmagick-2.0.6RC1-8.5.patch and this file, for 8.6 alone): the two exception classes are registered as subclasses of zend_ce_exception (PHP 8.5 removed zend_exception_get_default()); for 8.6 also offsetof() for XtOffsetOf(), which 8.6 removed. No release of gmagick, nor its git master (last changed 10.10.2021), supports PHP 8.5 or 8.6.
> - igbinary 3.2.16 ([igbinary/igbinary @ `8326f6a69ebb`](https://github.com/igbinary/igbinary/tree/8326f6a69ebb30dd6258dd536eb0914454fbf146)): `--enable-igbinary`; the igbinary serializer of redis and memcached: `--enable-redis-igbinary`, `--enable-memcached-igbinary`; patch `igbinary-3.2.16-8.6.patch`: For PHP 8.6 (this file, for 8.6 alone; igbinary-3.2.16-8.5.patch for 8.5), which igbinary 3.2.16 does not support: php_igbinary.h includes Zend/zend_smart_string.h instead of ext/standard/php_smart_string.h (removed in 8.5), zval_ptr_dtor_nogc() for the removed zval_dtor(), and the unserialize callback (unserialize_callback_func) taken as the zend_string 8.6 makes of it.
> - excimer 1.2.8 ([wikimedia/excimer @ `563e37489270`](https://github.com/wikimedia/excimer/tree/563e37489270a4212aa6bcf4cbf5dff1515a360f)): `--enable-excimer`; patch `excimer-1.2.8.patch`: Build inside php-src as ext/excimer (bundled by this fork) and on FreeBSD: pass -fvisibility=hidden for the excimer sources only (config.m4 added it to CFLAGS, which inside php-src is that of the whole build); on FreeBSD take the thread id for SIGEV_THREAD_ID from pthread_getthreadid_np(), as FreeBSD has neither gettid() nor SYS_gettid, so the timer backend of 1.2.4 and later did not compile there (the FreeBSD port devel/pecl-excimer stays at 1.2.3).
> - mcrypt 1.0.9 ([php/pecl-encryption-mcrypt @ `ee7378051c17`](https://github.com/php/pecl-encryption-mcrypt/tree/ee7378051c1776414ee6a459d16942e3f9acdbfc)): `--with-mcrypt=/usr/local` (package `libmcrypt`); patch `mcrypt-1.0.9-8.6.patch`: For PHP 8.6 (this file, for 8.6 alone), which mcrypt 1.0.9 does not support: the stream filter mcrypt.* with the seek operation 8.6 added to php_stream_filter_ops (none), its create function with the bool persistent of 8.6, php_stream_filter_alloc() of 8.6, and its INI directories read with zend_ini_string_literal(), as 8.6 removed INI_STR().
> - ssh2 1.6.0 ([php/pecl-networking-ssh2 @ `37afb36ed226`](https://github.com/php/pecl-networking-ssh2/tree/37afb36ed226b740b824c0538b8550829910f787)): `--with-ssh2=/usr/local` (package `libssh2`)
> - gearman 2.2.1 ([php/pecl-networking-gearman @ `554a7c93b028`](https://github.com/php/pecl-networking-gearman/tree/554a7c93b0285835ad487aa601b905c431d999f9)): `--with-gearman=/usr/local` (package `gearmand` or `gearmand-openssl` of azsupport/ports); patch `gearman-2.2.1-8.6.patch`: For PHP 8.6 (this file, for 8.6 alone), which gearman 2.2.1 does not support: offsetof() for XtOffsetOf(), which 8.6 removed.
>
> **Bundled curl** (commit "Bundle curl"), used only with `--with-curl=bundled`:
>
> - curl 8.23.0 ([release tarball](https://github.com/curl/curl/releases/download/curl-8_23_0/curl-8.23.0.tar.xz), SHA-256 `8dadd7d2536a314f`) in `ext/curl/libcurl`; patch `curl-8.23.0.patch` (freebsd-ports): FreeBSD ports patch of the curl configure: accept -D in CFLAGS and -l in LDFLAGS, keep the -O flags of CFLAGS (PR 150854, 177401, 180944); conncache: an idle HTTP/1.1 connection with input pending is not reused (the stray bytes came back as the response to the next request, and every later one was shifted), and the libraries it needs in `ext/curl/deps`: c-ares 1.34.9, nghttp2 1.71.0, brotli 1.2.1, zstd 1.6.0, libidn2 2.3.8, libpsl 0.23.3, libssh2 1.11.1, with the public suffix list of 30.11.2026 (their upstream release files, [`freebsd/curl-deps.conf`](https://github.com/azsupport/php-src/blob/HEAD/freebsd/curl-deps.conf)). `--with-curl=bundled` builds all of it into PHP, static, with the OpenSSL of the build (3.0 or later, so not FreeBSD 13.x base): no package needed. c-ares resolves names (a lookup that runs into the timeout ends at once); left out: IMAP, POP3, SMTP, WebSocket, NTLM, DICT, Gopher, IPFS, MQTT, RTSP, Telnet, TFTP, LDAP, GSSAPI; SCP and SFTP with libssh2. Plain `--with-curl` still takes the libcurl of the system.
>
> **Bundled PCRE** (commit "Bundle PCRE"):
>
> - PCRE2 10.49 ([release tarball](https://github.com/PCRE2Project/pcre2/releases/download/pcre2-10.49/pcre2-10.49.tar.bz2), SHA-256 `53c156e1ba416a20`, the same as in freebsd-ports `devel/pcre2`) in `ext/pcre/pcre2lib` instead of the copy upstream bundles; every function of it is renamed to `php_pcre*` (`main/php_compat.h`), so a PCRE library that another module loads into the same process (the libpcre2 of Apache) stays separate. `--with-external-pcre` still takes the library of the system.
>
> **Build options of this fork** (commit "Add the build options of this fork"), off unless given to configure:
>
> - `--disable-extension-loading`: PHP loads no extensions at run time: extension= and zend_extension= lines, dl() and php -z are refused with a warning that names the file, a line for an extension that is built in (extension=mysqli) is skipped quietly, phpinfo() shows "Dynamic Library Support: disabled", and configure stops when an extension would be built as .so (OPcache is always built in since PHP 8.5). Without the option nothing changes.
> - `PHP_BUILD_PROVIDER=<text> in the environment of configure`: in the HTML of phpinfo() an https:// address in the row "Build Provider" (PHP_BUILD_PROVIDER of configure) is a link; as text, and without an address, the row is that of upstream. Without the variable there is no row, as before.
>
> The upstream `.github/` CI configuration is removed so that php-src CI does not
> run in this fork. Provided as is, without warranty, by [aZsupport.com](https://azsupport.com).

> [!WARNING]
> **Interim security backports by azsupport** (commit "Backport security fixes"),
> carried only until the upstream branch has its own fix; not reviewed upstream:
>
> - mysqlnd, the greeting of the server: the 12 bytes of the second part of the scramble were copied when one byte of them was left in the packet, so that a greeting that ended inside them gave the bytes after the packet in the command buffer, or after that buffer, to the scramble (an over-read a hostile or man-in-the-middle server triggers; the fix of GHSA-r6x9-5r99-36j7 left it out, php-src has it too); the 12 bytes and the 0x0 after them have to be in the packet now, otherwise the greeting fails as too short. Two tests for the fake MySQL server, their scenarios in ext/mysqli/tests/fake_server.inc (azsupport: our check of PHP 5.6 (backport-mysqlnd-overread.patch, 22.10.2026 to 04.12.2026) with its test and scenario, the bound of php-src pull request 26018 (Ian Mattas, 02.12.2026, open, not merged): it counts the 0x0 after the 12 bytes too, stricter than our check, and a greeting of MySQL or MariaDB always has it; the second test is for that byte)
> - SOAP: the DTD node that the fix of GHSA-4646-p932-gw34 keeps in the document is named after its DOCTYPE, so the lookups of an element by its name (the Envelope of a request, the definitions of a WSDL, a schema) could take the DTD for that element and read its fields as those of an element; only elements match now, and the root is copied when the to_xml() callback of a typemap puts a DOCTYPE or a processing instruction before it (GH-25628); with its tests (php-src commit 7d0baa8ae035620eee1b1f6187b3668cbfa3ac62 (Jakub Zelenka, 19.11.2026, merged 30.11.2026), without its NEWS, as the PHP-8.6 branch has it (php-8.6.1RC1 of 01.12.2026, NEWS: GH-25628); not in php-8.6.0: sync.sh skips this file once a release of 8.6 has it)

The original PHP README follows.
<!-- freebsd-notes:end -->

<div align="center">
    <a href="https://www.php.net">
        <img
            alt="PHP"
            src="https://www.php.net/images/logos/new-php-logo.svg"
            width="150">
    </a>
</div>

# The PHP Interpreter

PHP is a popular general-purpose scripting language that is especially suited to
web development. Fast, flexible and pragmatic, PHP powers everything from your
blog to the most popular websites in the world.

PHP is distributed under the [Modified BSD License](LICENSE)
(SPDX-License-Identifier: `BSD-3-Clause`).

[![Test](https://github.com/php/php-src/actions/workflows/test.yml/badge.svg)](https://github.com/php/php-src/actions/workflows/test.yml)
[![Fuzzing Status](https://oss-fuzz-build-logs.storage.googleapis.com/badges/php.svg)](https://issues.oss-fuzz.com/issues?q=project:php)

## Documentation

The PHP manual is available at [php.net/docs](https://www.php.net/docs).

## Installation

### Prebuilt packages and binaries

Prebuilt packages and binaries can be used to get up and running fast with PHP.

For Windows, the PHP binaries can be obtained from
[windows.php.net](https://windows.php.net). After extracting the archive the
`*.exe` files are ready to use.

For other systems, see the [installation chapter](https://www.php.net/install).

### Building PHP source code

*For Windows, see [Build your own PHP on Windows](https://wiki.php.net/internals/windows/stepbystepbuild_sdk_2).*

For a minimal PHP build from Git, you will need autoconf, bison, and re2c. For
a default build, you will additionally need libxml2 and libsqlite3.

On Ubuntu, you can install these using:

```shell
sudo apt install -y pkg-config build-essential autoconf bison re2c libxml2-dev libsqlite3-dev
```

On Fedora, you can install these using:

```shell
sudo dnf install re2c bison autoconf make ccache libxml2-devel sqlite-devel
```

On MacOS, you can install these using `brew`:

```shell
brew install autoconf bison re2c libiconv libxml2 sqlite
```

or with `MacPorts`:

```shell
sudo port install autoconf bison re2c libiconv libxml2 sqlite3
```

Generate configure:

```shell
./buildconf
```

Configure your build. `--enable-debug` is recommended for development, see
`./configure --help` for a full list of options.

```shell
# For development
./configure --enable-debug
# For production
./configure
```

Build PHP. To speed up the build, specify the maximum number of jobs using the
`-j` argument:

```shell
make -j4
```

The number of jobs should usually match the number of available cores, which
can be determined using `nproc`.

## Testing PHP source code

PHP ships with an extensive test suite, the command `make test` is used after
successful compilation of the sources to run this test suite.

Tests run in parallel by default, using up to 10 detected logical processors.
Set `-jN` in `TEST_PHP_ARGS` or `TESTS` to override the worker count:

```shell
make TEST_PHP_ARGS=-j4 test
```

This runs `make test` with a maximum of 4 concurrent jobs. Alternatively,
use `-j1` to run tests sequentially.

Use the `TEST_PHP_ARGS` or `TESTS` variable to test only specific directories:

```shell
make TESTS=tests/lang/ test
```

The [qa.php.net](https://qa.php.net) site provides more detailed info about
testing and quality assurance.

## Installing PHP built from source

After a successful build (and test), PHP may be installed with:

```shell
make install
```

Depending on your permissions and prefix, `make install` may need superuser
permissions.

## PHP extensions

Extensions provide additional functionality on top of PHP. PHP consists of many
essential bundled extensions. Additional extensions can be found on the
[PIE Extensions](https://packagist.org/extensions) list, and installed with
[🥧 PIE, the PHP Installer for Extensions](https://github.com/php/pie) or the
deprecated PHP Extension Community Library - [PECL](https://pecl.php.net).

## Contributing

The PHP source code is located in the Git repository at
[github.com/php/php-src](https://github.com/php/php-src). Contributions are most
welcome by forking the repository and sending a pull request.

Discussions are done on GitHub, but depending on the topic can also be relayed
to the official PHP developer mailing list internals@lists.php.net.

New features require an RFC and must be accepted by the developers. See
[Request for comments - RFC](https://wiki.php.net/rfc) and
[Voting on PHP features](https://wiki.php.net/rfc/voting) for more information
on the process.

Bug fixes don't require an RFC. If the bug has a GitHub issue, reference it in
the commit message using `GH-NNNNNN`. Use `#NNNNNN` for tickets in the old
[bugs.php.net](https://bugs.php.net) bug tracker.

    Fix GH-7815: php_uname doesn't recognise latest Windows versions
    Fix #55371: get_magic_quotes_gpc() throws deprecation warning

See [Git workflow](https://wiki.php.net/vcs/gitworkflow) for details on how pull
requests are merged.

### Guidelines for contributors

See further documents in the repository for more information on how to
contribute:

- [Contributing to PHP](/CONTRIBUTING.md)
- [PHP coding standards](/CODING_STANDARDS.md)
- [Internal documentation](https://php.github.io/php-src/)
- [Mailing list rules](/docs/mailinglist-rules.md)
- [PHP release process](/docs/release-process.md)

## Credits

For the list of people who've put work into PHP, please see the
[PHP credits page](https://www.php.net/credits.php).
