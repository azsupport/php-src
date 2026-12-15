<!-- freebsd-notes:start -->
> [!IMPORTANT]
> **This is `azsupport/php-src`, branch `freebsd/8.4`: not an official PHP release.**
>
> Official PHP 8.4.28 release ([php/php-src](https://github.com/php/php-src), tag `php-8.4.28`) plus a few FreeBSD ports patches, for building PHP by hand on FreeBSD.
>
> | | |
> |---|---|
> | Upstream | [php/php-src `php-8.4.28`](https://github.com/php/php-src/tree/php-8.4.28) @ `6c4c8ecd1c66` |
> | PHP version | 8.4.28 (`phpversion()` unchanged); `php -v` adds `(fork: 261215-fbsd-6c4c8ecd)` |
> | FreeBSD patches | from freebsd-ports `lang/php84` @ `1a235373d266`: applied and not applied, below |
> | Ready-to-build tarball | [freebsd-8.4-latest](https://github.com/azsupport/php-src/releases/tag/freebsd-8.4-latest): `configure` and parsers are pre-generated, no autoconf/bison/re2c needed |
> | Updated | 15.12.2026 (UTC), automatically by [tools/sync.sh](https://github.com/azsupport/php-src/blob/HEAD/tools/sync.sh) |
>
> **FreeBSD ports patches** from freebsd-ports [`lang/php84` @ `1a235373d266`](https://github.com/freebsd/freebsd-ports/tree/1a235373d266/lang/php84/files):
>
> **Applied** (commit "Apply curated FreeBSD ports patches"):
>
> - `patch-TSRM_TSRM.c` (`TSRM/TSRM.c`): Do not use the Linux aarch64 TLS assembly on FreeBSD (no effect on amd64).
> - `patch-build_Makefile.global` (`build/Makefile.global`): 'make test' does not stop when the egrep that copies the loaded php.ini and the scanned .ini files into tmp-php.ini finds nothing (an empty php.ini, a scan directory without .ini files): BSD make runs the recipe with sh -e.
> - `patch-ext_hash_xxhash_xxhash.h` (`ext/hash/xxhash/xxhash.h`): xxHash on PowerPC with VSX and on s390x: altivec.h and s390intrin.h included with bool, vector and pixel saved and restored (push_macro/pop_macro), as xxHash upstream; no effect on amd64.
> - `patch-ext_pcre_php__pcre.h` (`ext/pcre/php_pcre.h`): With --with-external-pcre, include the system <pcre2.h> as the port does; no effect with the bundled PCRE.
> - `patch-sapi_apache2handler_config.m4` (`sapi/apache2handler/config.m4`): 'make install' installs the module without editing httpd.conf (no apxs -a).
> - `patch-sapi_fpm_www.conf.in` (`sapi/fpm/www.conf.in`): Document that IPv4-mapped addresses are disabled by default on FreeBSD.
>
> **Not applied:**
>
> - `patch-configure.ac`: ports build layout: makes php_config.h include ext/php_config.h, which only the port's Makefile creates (a hand build fails without it), drops the configure pthreads check and sets the ports' PEAR include_path
> - `libressl-patch-ext_openssl_openssl.c`: only for builds against LibreSSL (the port applies it only then)
> - `php_session.h`: the full source tree has its own ext/session/php_session.h; the port's copy only serves building ext/soap as a separate package without the session sources
> - `php_fpm.in`: the rc.d script of the port, not a source patch; your own rc.d scripts stay in use
> - `patch-php.ini-development`, `patch-php.ini-production`: the temporary mitigation of CVE-2026-115560 and CVE-2026-109619 (session.upload_progress.enabled = Off in the templates), applied from 23.10.2026 until 13.12.2026: the fixed releases (PHP 8.2.36, 8.3.37, 8.4.28, 8.5.13 of 19.11.2026, and those before them for CVE-2026-109619) are what this branch builds, so the default of upstream stays
>
> **Build compatibility patches by azsupport** (commit "Apply build compatibility patches"):
>
> - `compat-apache-module-name.patch`: make install puts the Apache module into the modules directory of Apache as libphp84.so instead of libphp.so (every branch of this fork: libphpXY.so), so that the builds of several PHP versions do not overwrite each other. httpd.conf is not changed: the install names the LoadModule line it needs. (azsupport)
> - `compat-opcache-huge-code-pages.patch`: opcache.huge_code_pages works on FreeBSD: the code of PHP goes onto 2 MB pages of physical memory with one mmap of an anonymous largepage shm object (shm_create_largepage(3), FreeBSD 13 and later) over it, read and execute only: never writable, never writable and executable, never absent, also with kern.elf64.allow_wx=0; with no free 2 MB pages nothing changes and nothing is said (a line of the debug level). The FreeBSD code of opcache.so (php-src 6a8260a0, 2018) took the addresses of its own sysctl buffer for those of the program and never moved anything, silently; its move maps the code writable and executable with MAP_FIXED, which FreeBSD with W^X refuses after it has removed the code. An OPcache built into PHP (--enable-opcache-static) uses it too: the swap is safe for the code that runs. configure links the programs of PHP with -z max-page-size=2097152 on FreeBSD/amd64, as php-src does on Linux: they load at a 2 MB boundary, the same blocks of the code are taken at every start, and the block the code ends in, where the executor is, is taken too. (azsupport (aZ, 15.12.2026), the same code as freebsd/patches/8.5/compat-opcache-huge-code-pages.patch; applies with patch -F0 on php-8.4.28)
>
> **PECL extensions**: not in this tree; each is a port of its own in [azsupport/ports](https://github.com/azsupport/ports) (`<category>/phpXY-<name>`: its version, archive and patches), and [`tools/pecl.sh`](https://github.com/azsupport/php-src/blob/HEAD/tools/pecl.sh) puts those the configure options ask for into `ext/` (then `./buildconf --force`, which needs autoconf).
>
> **Bundled curl** (commit "Bundle curl"), used only with `--with-curl=bundled`:
>
> - curl 8.24.0 ([release tarball](https://github.com/curl/curl/releases/download/curl-8_24_0/curl-8.24.0.tar.xz), SHA-256 `fc2186817a3966cc`) in `ext/curl/libcurl`; patch `curl-8.24.0.patch` (freebsd-ports): FreeBSD ports patch of the curl configure: accept -D in CFLAGS and -l in LDFLAGS, keep the -O flags of CFLAGS (PR 150854, 177401, 180944), and the libraries it needs in `ext/curl/deps`: c-ares 1.34.9, nghttp2 1.71.0, brotli 1.2.1, zstd 1.6.0, libidn2 2.3.8, libpsl 0.23.3, libssh2 1.11.1, with the public suffix list of 30.11.2026 (their upstream release files, [`freebsd/curl-deps.conf`](https://github.com/azsupport/php-src/blob/HEAD/freebsd/curl-deps.conf)). `--with-curl=bundled` builds all of it into PHP, static, with the OpenSSL of the build (3.0 or later, so not FreeBSD 13.x base): no package needed. c-ares resolves names (a lookup that runs into the timeout ends at once); left out: IMAP, POP3, SMTP, WebSocket, NTLM, DICT, Gopher, IPFS, MQTT, RTSP, Telnet, TFTP, LDAP, GSSAPI; SCP and SFTP with libssh2. Plain `--with-curl` still takes the libcurl of the system.
>
> **Bundled PCRE** (commit "Bundle PCRE"):
>
> - PCRE2 10.49 ([release tarball](https://github.com/PCRE2Project/pcre2/releases/download/pcre2-10.49/pcre2-10.49.tar.bz2), SHA-256 `53c156e1ba416a20`, the same as in freebsd-ports `devel/pcre2`) in `ext/pcre/pcre2lib` instead of the copy upstream bundles; every function of it is renamed to `php_pcre*` (`main/php_compat.h`), so a PCRE library that another module loads into the same process (the libpcre2 of Apache) stays separate. `--with-external-pcre` still takes the library of the system.
>
> **Build options of this fork** (commit "Add the build options of this fork"), off unless given to configure:
>
> - `--enable-opcache-static`: OPcache built into PHP instead of opcache.so, as PHP 8.5 always does: the module registers the zend_extension in its MINIT, and the startup of the zend_extension registers the INI entries after its globals, in the order opcache.so has. No zend_extension line is needed; zend_extension=opcache.so is skipped quietly, also when an old opcache.so is still in extension_dir. Without the option opcache.so is built as before. Not with ZTS and the JIT: before PHP 8.5 the JIT reaches thread-local data in a way that works only from opcache.so, so configure stops (add --disable-opcache-jit, or build opcache.so). With OPcache built in, opcache.huge_code_pages works on FreeBSD 13 and later as with opcache.so (compat-opcache-huge-code-pages.patch: its swap of the mapping is safe for the code that runs); elsewhere it is ignored with one warning at startup (ini_get and phpinfo still show the configured value), since the move of php-src before 8.5 would remap the remapping code too and crash.
> - `--disable-extension-loading`: PHP loads no extensions at run time: extension= and zend_extension= lines, dl() and php -z are refused with a warning that names the file, a line for an extension that is built in (extension=mysqli) is skipped quietly, phpinfo() shows "Dynamic Library Support: disabled", and configure stops when an extension would be built as .so (OPcache: --enable-opcache-static). Without the option nothing changes.
> - `PHP_BUILD_PROVIDER=<text> in the environment of configure`: in the HTML of phpinfo() each https:// address in the row "Build Provider" (PHP_BUILD_PROVIDER of configure) is a link; as text, and without an address, the row is that of upstream. Without the variable there is no row, as before.
>
> The upstream `.github/` CI configuration is removed so that php-src CI does not
> run in this fork. Provided as is, without warranty, by [aZBSD.com](https://azbsd.com) and [aZsupport.com](https://azsupport.com).

> [!WARNING]
> **Interim security backports by azsupport** (commit "Backport security fixes"),
> carried only until the upstream branch has its own fix; not reviewed upstream:
>
> - mysqlnd, the greeting of the server: the 12 bytes of the second part of the scramble were copied when one byte of them was left in the packet, so that a greeting that ended inside them gave the bytes after the packet in the command buffer, or after that buffer, to the scramble (an over-read a hostile or man-in-the-middle server triggers; the fix of GHSA-r6x9-5r99-36j7 left it out, php-src has it too); the 12 bytes and the 0x0 after them have to be in the packet now, otherwise the greeting fails as too short. Two tests for the fake MySQL server, their scenarios in ext/mysqli/tests/fake_server.inc (azsupport: our check of PHP 5.6 (backport-mysqlnd-overread.patch, 22.10.2026 to 04.12.2026) with its test and scenario, the bound of php-src pull request 26018 (Ian Mattas, 02.12.2026, open, not merged): it counts the 0x0 after the 12 bytes too, stricter than our check, and a greeting of MySQL or MariaDB always has it; the second test is for that byte)
> - SOAP: the DTD node that the fix of GHSA-4646-p932-gw34 keeps in the document is named after its DOCTYPE, so the lookups of an element by its name (the Envelope of a request, the definitions of a WSDL, a schema) could take the DTD for that element and read its fields as those of an element; only elements match now, and the root is copied when the to_xml() callback of a typemap puts a DOCTYPE or a processing instruction before it (GH-25628); with its tests (php-src commit 7d0baa8ae035620eee1b1f6187b3668cbfa3ac62 (Jakub Zelenka, 19.11.2026, merged 30.11.2026; not in php-8.2.36, php-8.3.37, php-8.4.28, php-8.5.13), without its NEWS; Remi Collet's 7.4 and 8.1 branches carry it since 04.12.2026 (98b160acdf, 8acdc6cbe2))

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
blog to the most popular websites in the world. PHP is distributed under the
[PHP License v3.01](LICENSE).

[![Push](https://github.com/php/php-src/actions/workflows/push.yml/badge.svg)](https://github.com/php/php-src/actions/workflows/push.yml)
[![Fuzzing Status](https://oss-fuzz-build-logs.storage.googleapis.com/badges/php.svg)](https://bugs.chromium.org/p/oss-fuzz/issues/list?sort=-opened&can=1&q=proj:php)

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

    sudo apt install -y pkg-config build-essential autoconf bison re2c \
                        libxml2-dev libsqlite3-dev

On Fedora, you can install these using:

    sudo dnf install re2c bison autoconf make libtool ccache libxml2-devel sqlite-devel

Generate configure:

    ./buildconf

Configure your build. `--enable-debug` is recommended for development, see
`./configure --help` for a full list of options.

    # For development
    ./configure --enable-debug
    # For production
    ./configure

Build PHP. To speed up the build, specify the maximum number of jobs using `-j`:

    make -j4

The number of jobs should usually match the number of available cores, which
can be determined using `nproc`.

## Testing PHP source code

PHP ships with an extensive test suite, the command `make test` is used after
successful compilation of the sources to run this test suite.

It is possible to run tests using multiple cores by setting `-jN` in
`TEST_PHP_ARGS`:

    make TEST_PHP_ARGS=-j4 test

Shall run `make test` with a maximum of 4 concurrent jobs: Generally the maximum
number of jobs should not exceed the number of cores available.

The [qa.php.net](https://qa.php.net) site provides more detailed info about
testing and quality assurance.

## Installing PHP built from source

After a successful build (and test), PHP may be installed with:

    make install

Depending on your permissions and prefix, `make install` may need super user
permissions.

## PHP extensions

Extensions provide additional functionality on top of PHP. PHP consists of many
essential bundled extensions. Additional extensions can be found in the PHP
Extension Community Library - [PECL](https://pecl.php.net).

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
