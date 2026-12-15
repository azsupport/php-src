<!-- freebsd-notes:start -->
> [!IMPORTANT]
> **This is `azsupport/php-src`, branch `freebsd/7.4`: not an official PHP release.**
>
> PHP 7.4 is end-of-life upstream. This branch follows Remi Collet's community security backports ([remicollet/php-src-security](https://github.com/remicollet/php-src-security), branch `PHP-7.4-security-backports`) and adds a few FreeBSD ports patches, for building PHP 7.4 by hand on FreeBSD.
>
> | | |
> |---|---|
> | Upstream | [remicollet/php-src-security `PHP-7.4-security-backports`](https://github.com/remicollet/php-src-security/tree/PHP-7.4-security-backports) @ `c9410b00d4a8` |
> | PHP version | 7.4.33 (`phpversion()` unchanged); `php -v` adds `(fork: 261215-fbsd-c9410b00)` |
> | FreeBSD patches | from freebsd-ports `lang/php74` @ `036685c034ba`: applied and not applied, below |
> | Ready-to-build tarball | [freebsd-7.4-latest](https://github.com/azsupport/php-src/releases/tag/freebsd-7.4-latest): `configure` and parsers are pre-generated, no autoconf/bison/re2c needed |
> | Updated | 15.12.2026 (UTC), automatically by [tools/sync.sh](https://github.com/azsupport/php-src/blob/HEAD/tools/sync.sh) |
>
> **FreeBSD ports patches** from freebsd-ports [`lang/php74` @ `036685c034ba`](https://github.com/freebsd/freebsd-ports/tree/036685c034ba/lang/php74/files):
>
> **Applied** (commit "Apply curated FreeBSD ports patches"):
>
> - `patch-build_Makefile.global` (`build/Makefile.global`): 'make test' does not stop when the egrep that copies the loaded php.ini and the scanned .ini files into tmp-php.ini finds nothing (an empty php.ini, a scan directory without .ini files): BSD make runs the recipe with sh -e.
> - `patch-sapi_apache2handler_config.m4` (`sapi/apache2handler/config.m4`): 'make install' installs the module without editing httpd.conf (no apxs -a).
> - `patch-sapi_fpm_config.m4` (`sapi/fpm/config.m4`): Report the listen queue via SO_LISTENQLEN; FreeBSD's struct tcp_info lacks the Linux fields.
> - `patch-sapi_fpm_www.conf.in` (`sapi/fpm/www.conf.in`): Document that IPv4-mapped addresses are disabled by default on FreeBSD.
>
> **Not applied:**
>
> - `patch-configure.ac`: three hunks are the ports build layout, which makes php_config.h include ext/php_config.h that only the port's Makefile creates (a hand build fails without it), drops the configure pthreads check and sets the ports' PEAR include_path, and two do not matter here: the nanosleep hunk (libc before librt) would only drop a NEEDED librt.so.1 (librt is part of the base system), and php-src has no include/ for the header hunk to leave out. The port has no ifunc hunk; the fork takes that of lang/php83 (compat-freebsd-ifunc.patch; aZ, 09.11.2026), so configure checks the ifunc and target attributes on FreeBSD too
> - `patch-ext_mysqli_mysqli__api.c`, `patch-ext_mysqli_mysqli__nonapi.c`, `patch-ext_mysqli_mysqli__prop.c`, `patch-ext_mysqli_php__mysqli__structs.h`: ports split packaging of ext/mysqli (built alone with phpize, where the ext/mysqlnd headers are missing); not needed when building from the full source tree
> - `patch-ext_pcre_pcre2lib_sljit_sljitConfigInternal.h`: PowerPC 32-bit, for the copy of PCRE2 that upstream bundles; this fork bundles PCRE2 10.49 instead (freebsd/pcre.conf), whose sljit already leaves out __builtin___clear_cache on every PowerPC (SLJIT_CONFIG_PPC, 32 and 64 bit), so its change is there already
> - `php-fpm.in`: the rc.d script of the port, not a source patch; your own rc.d scripts stay in use
>
> **Build compatibility patches by azsupport** (commit "Apply build compatibility patches"):
>
> - `compat-apache-module-name.patch`: make install puts the Apache module into the modules directory of Apache as libphp74.so instead of libphp7.so (every branch of this fork: libphpXY.so), so that the builds of several PHP versions do not overwrite each other. httpd.conf is not changed: the install names the LoadModule line it needs. (azsupport)
> - `compat-c99.patch`: Fix configure test programs that clang 16 and newer (FreeBSD 14/15 base: clang 19) and gcc 14 and newer reject for their implicit int return type or an implicit function declaration, so they failed silently: whether write(2) to stdout works (the CLI then wrote through stdio instead of write(2)), the run check of PHP_CHECK_FUNC_LIB (functions found only in a separate library), the reentrant time function type, and the GNU libiconv check of iconv (printf without <stdio.h>: a GCC build took libiconv for an unknown iconv, dropped -liconv from the later checks and lost errno support, ICONV_SUPPORTS_ERRNO 0). The sources need no change for those compilers. (azsupport; configure results checked against a run with those errors turned into warnings: identical main/php_config.h)
> - `compat-curl-openssl3.patch`: ext/curl configure: libcurl built with OpenSSL 3 is no longer taken for an old OpenSSL (the check knew only "OpenSSL/1.1"), which defined HAVE_CURL_OLD_OPENSSL, required openssl.pc and linked curl.so with libssl and libcrypto for nothing (the locking callbacks are for ZTS builds of OpenSSL before 1.1). The check program of php-src 8.3 and later, with <stdio.h> for its sscanf. (php-src b222c020bf (GH-13262, 14.02.2024): the check program only)
> - `compat-freebsd-ifunc.patch`: configure checks the ifunc and target function attributes on FreeBSD too, as the official port of PHP 8.3 does, so that PHP picks its SIMD code by the CPU at run time. Upstream 7.4 skips both checks on FreeBSD (PHP bug #77284, FreeBSD 11), and that code ran only where the -march of the build had the instructions. Its SIMD code (base64 with SSSE3 and AVX2, the string functions with SSE4.2) is all in x86-64-v3, so a v3 build is the same; with x86-64-v2 base64 gets AVX2 where the CPU has it. (freebsd-ports lang/php83/files/patch-configure.ac @ eb0100f974b6, its ifunc hunk only, the same change; lang/php74 has no such hunk, the fork takes that of 8.3 (aZ, 09.11.2026))
> - `compat-opcache-huge-code-pages.patch`: opcache.huge_code_pages works on FreeBSD: the code of PHP goes onto 2 MB pages of physical memory with one mmap of an anonymous largepage shm object (shm_create_largepage(3), FreeBSD 13 and later) over it, read and execute only: never writable, never writable and executable, never absent, also with kern.elf64.allow_wx=0; with no free 2 MB pages nothing changes and nothing is said (a line of the debug level). The FreeBSD code of opcache.so (php-src 6a8260a0, 2018) took the addresses of its own sysctl buffer for those of the program and never moved anything, silently; its move maps the code writable and executable with MAP_FIXED, which FreeBSD with W^X refuses after it has removed the code. An OPcache built into PHP (--enable-opcache-static) uses it too: the swap is safe for the code that runs. configure links the programs of PHP with -z max-page-size=2097152 on FreeBSD/amd64, as php-src does on Linux: they load at a 2 MB boundary, the same blocks of the code are taken at every start, and the block the code ends in, where the executor is, is taken too. (azsupport (aZ, 15.12.2026), the same code as freebsd/patches/8.5/compat-opcache-huge-code-pages.patch; applies with patch -F0 on the Remi Collet branch PHP-7.4-security-backports at c9410b00d4a8 (PHP 7.4.33))
> - `compat-openssl3.patch`: Build and run against OpenSSL 3 (FreeBSD 14/15 base): guard OPENSSL_SSLV23_PADDING (gone in OpenSSL 3), with --with-openssl-legacy-provider (the option of PHP 8.4, off by default) load the legacy provider for RC4 (the default of openssl_seal()), Blowfish, DES, RC2, CAST5 and MD4, and return only the public part from openssl_csr_get_public_key(). No change with OpenSSL 1.1. (azsupport; padding guard and CSR public key extraction as in php-src PHP-8.1 ext/openssl/openssl.c, provider loading per OSSL_PROVIDER_load(3), its configure option as in php-src PHP-8.4 (GH-13951); tested against OpenSSL 3.5.6)
>
> **PECL extensions**: not in this tree; each is a port of its own in [azsupport/ports](https://github.com/azsupport/ports) (`<category>/phpXY-<name>`: its version, archive and patches), and [`tools/pecl.sh`](https://github.com/azsupport/php-src/blob/HEAD/tools/pecl.sh) puts those the configure options ask for into `ext/` (then `./buildconf --force`, which needs autoconf).
>
> **Bundled curl** (commit "Bundle curl"), used only with `--with-curl=bundled`:
>
> - curl 8.24.0 ([release tarball](https://github.com/curl/curl/releases/download/curl-8_24_0/curl-8.24.0.tar.xz), SHA-256 `fc2186817a3966cc`) in `ext/curl/libcurl`; patch `curl-8.24.0.patch` (freebsd-ports): FreeBSD ports patch of the curl configure: accept -D in CFLAGS and -l in LDFLAGS, keep the -O flags of CFLAGS (PR 150854, 177401, 180944), and the libraries it needs in `ext/curl/deps`: c-ares 1.34.9, nghttp2 1.71.0, brotli 1.2.1, zstd 1.6.0, libidn2 2.3.8, libpsl 0.23.3, libssh2 1.11.1, with the public suffix list of 30.11.2026 (their upstream release files, [`freebsd/curl-deps.conf`](https://github.com/azsupport/php-src/blob/HEAD/freebsd/curl-deps.conf)). `--with-curl=bundled` builds all of it into PHP, static, with the OpenSSL of the build (3.0 or later, so not FreeBSD 13.x base): no package needed. c-ares resolves names (a lookup that runs into the timeout ends at once); left out: IMAP, POP3, SMTP, WebSocket, NTLM, DICT, Gopher, IPFS, MQTT, RTSP, Telnet, TFTP, LDAP, GSSAPI; SCP and SFTP with libssh2. Plain `--with-curl` still takes the libcurl of the system.
>
> **Bundled PCRE** (commit "Bundle PCRE"):
>
> - PCRE2 10.49 ([release tarball](https://github.com/PCRE2Project/pcre2/releases/download/pcre2-10.49/pcre2-10.49.tar.bz2), SHA-256 `53c156e1ba416a20`, the same as in freebsd-ports `devel/pcre2`) in `ext/pcre/pcre2lib` instead of the copy upstream bundles; every function of it is renamed to `php_pcre*` (`main/php_compat.h`), so a PCRE library that another module loads into the same process (the libpcre2 of Apache) stays separate; `tests-7.4.patch`: ext/pcre tests that print messages of the library: the wording of PCRE2 10.37+ ("atomic assertion expected", the offset after the character) as well as the old one, as php-src has them since 8.1 and 8.3. `--with-external-pcre` still takes the library of the system.
>
> **Build options of this fork** (commit "Add the build options of this fork"), off unless given to configure:
>
> - `--enable-opcache-static`: OPcache built into PHP instead of opcache.so, as PHP 8.5 always does: the module registers the zend_extension in its MINIT, and the startup of the zend_extension registers the INI entries after its globals, in the order opcache.so has. No zend_extension line is needed; zend_extension=opcache.so is skipped quietly, also when an old opcache.so is still in extension_dir. With OPcache built in, opcache.huge_code_pages works on FreeBSD 13 and later as with opcache.so (compat-opcache-huge-code-pages.patch: its swap of the mapping is safe for the code that runs); elsewhere it is ignored with one warning at startup (ini_get and phpinfo still show the configured value), since the move of php-src before 8.5 would remap the remapping code too and crash. Without the option opcache.so is built as before.
> - `--disable-extension-loading`: PHP loads no extensions at run time: extension= and zend_extension= lines, dl() and php -z are refused with a warning that names the file, a line for an extension that is built in (extension=mysqli) is skipped quietly, phpinfo() shows "Dynamic Library Support: disabled", and configure stops when an extension would be built as .so (OPcache: --enable-opcache-static). Without the option nothing changes.
> - `PHP_BUILD_PROVIDER=<text> in the environment of configure`: configure takes PHP_BUILD_PROVIDER from its environment, as PHP 8.1 and later do, and phpinfo() shows it in the row "Build Provider" under "Build Date"; in the HTML of phpinfo() each https:// address in it is a link. Without the variable nothing changes.
>
> The upstream `.github/` CI configuration is removed so that php-src CI does not
> run in this fork. Provided as is, without warranty, by [aZBSD.com](https://azbsd.com) and [aZsupport.com](https://azsupport.com).

> [!WARNING]
> **Interim security backports by azsupport** (commit "Backport security fixes"),
> carried only until the upstream branch has its own fix; not reviewed upstream:
>
> - mysqlnd, the greeting of the server: the 12 bytes of the second part of the scramble were copied when one byte of them was left in the packet, so that a greeting that ended inside them gave the bytes after the packet in the command buffer, or after that buffer, to the scramble (an over-read a hostile or man-in-the-middle server triggers; the fix of GHSA-r6x9-5r99-36j7 left it out, php-src has it too); the 12 bytes and the 0x0 after them have to be in the packet now, otherwise the greeting fails as too short. Two tests for the fake MySQL server, their scenarios in ext/mysqli/tests/fake_server.inc (azsupport: our check of PHP 5.6 (backport-mysqlnd-overread.patch, 22.10.2026 to 04.12.2026) with its test and scenario, the bound of php-src pull request 26018 (Ian Mattas, 02.12.2026, open, not merged): it counts the 0x0 after the 12 bytes too, stricter than our check, and a greeting of MySQL or MariaDB always has it; the second test is for that byte)
> - OpenSSL 3 (that of the base system of FreeBSD 15) takes a TLS peer that closes the connection without close_notify for an attack on the end of the data: "SSL: ... unexpected eof while reading", a warning and a failed read in https://, ssl://, tls:// streams and SoapClient, where OpenSSL 1.1.1 gave the end of the data (bug #79589, GH-8369; many servers close so); SSL_OP_IGNORE_UNEXPECTED_EOF keeps the behaviour of OpenSSL 1.1.1, as PHP 8.1 and later do (php-src commit 74f75db0c3665677ec006cd379fd561feacffdc6 (Jakub Zelenka, 15.05.2022, PHP 8.1.7), as Ondřej Surý carries it for 7.4 (php7.4 7.4.33-31, debian/patches/0051-Fix-bug-79589-ssl3_read_n-unexpected-eof-while-readi.patch), with its test (the SKIPIF of 7.4; an online test, skipped with SKIP_ONLINE_TESTS))
> - ext/xml with libxml2 2.13 and later (that of azsupport is 2.15): _get_entity() of compat.c waited for parser states that libxml2 2.13 no longer sets, so the entities in attribute and entity values went to the default handler as text, data that is not in the document (<a hint="x&apos;y"> gave an extra ' to the character data handler; GH-14834, PEAR could not read its package.xml): only in the content of elements now (php-src commit 67259e451d5d58b4842776c5696a66d74e157609 (Niels Dossche, 05.07.2024, PHP 8.2.22), as pkgsrc carries it for lang/php74 and lang/php81 (patches/patch-ext_xml_compat.c) and MacPorts for php74, with its test (the SKIPIF of 7.4))
> - php_zip_pcre() (addPattern()) freed only the current name when a path was too long and returned, leaking the rest of the list (PHP 8.4.23, not in this branch); 0 for false (7.4 has no stdbool); its tests taken (php-src commit c4d4ceab2dc60f14322016bdc20a8fb9bd5d5a17 (ndossche, 06.06.2026, PHP 8.4.23))
> - getFromName() and getFromIndex() did not close the entry when zip_fread() failed or read nothing (PHP 8.4.23, not in this branch); its tests taken (php-src commit 17f67529fd797da80176fbf5a591e89bf974434b (ndossche, 06.06.2026, PHP 8.4.23))
> - GH-21705: getFromIndex() with ZipArchive::FL_UNCHANGED stated the current entry instead of the original, so it read the wrong length of a changed entry (PHP 8.4.24, not in this branch); brought onto php_zip_get_from() of 7.4 by hand; its tests taken (php-src commit bc3a7c7b175eccba23d215054ad871c0a8208c26 (Weilin Du, 03.07.2026, PHP 8.4.24))
> - GH-22649: setting the inherited comment of an entry again after the entry was overwritten used a comment libzip had freed (a use-after-free in PHP_ZIP_SET_FILE_COMMENT) (PHP 8.4.24, not in this branch); zend_bool and 1 (7.4 has no stdbool); its test with locateName() for the lastId of PHP 8; its tests taken (php-src commit ebed41a03b8b1f9135874d9aac1320d17eb37e95 (Weilin Du, 10.07.2026, PHP 8.4.24))
> - GH-23240: extractTo() took a failed read (the CRC error of a corrupted entry) for success and wrote the corrupt data, and getFromName() and getFromIndex() never read up to the CRC check and returned such data silently; read errors fail with a warning now (PHP 8.4.26, not in this branch); the n of php_zip_get_from() is an int here: zip_int64_t now; its tests taken (php-src commit 2a2b337392a1e8d522026b3441360692db373192 (David Carlier, 13.08.2026, PHP 8.4.26))
> - getNameIndex() cast the index to int, so an index past 2^32 wrapped and named another entry (PHP 8.4.26, not in this branch); its tests taken (php-src commit 473a7e04515f19612ade59e489671e5d49a0fab4 (David Carlier, 29.08.2026, PHP 8.4.26))
> - GH-23511: fstat() of a zip:// stream succeeded with an empty stat when the archive could not be opened (PHP 8.4.26, not in this branch); its tests taken (php-src commit 614afe7b09fd37c57f71a02fecfac33191ea141a (David Carlier, 29.08.2026, PHP 8.4.26))
> - extractTo() with an array of names that is not a list skipped the names whose key was not an index below the count (PHP 8.4.27, not in this branch); the switch of extractTo() of 7.4, php_zip_extract_file() has no index argument; its tests taken (php-src commit 214ed7eb93c181cc6f53dc3a4de2d72a38776b5a (David Carlier, 10.09.2026, PHP 8.4.27))
> - GH-21698: addGlob() did not free the glob() result when no file matched or open_basedir refused the match (PHP 8.4.21, not in this branch); with the array_init() of the no-match return here; its test expects NULL, which addGlob() returns here when open_basedir refuses the match; its tests taken (php-src commit 391ec277d5497dc0a801fd193905d021f1fb34a0 (David Carlier, 10.04.2026, PHP 8.4.21))
> - GHSA-3mg3-cr28-46gc (CVE-2026-129292, the PHP security release of 19.11.2026): FPM XSS within status endpoint via user and script; the fix of this branch (00922d4f01) escapes the request method, the URI, the query string, the user and the script for the HTML and XML pages only; for 7.4 these five fields escaped for the JSON page too, by an escaper of its own that writes them as php_json_encode_string() of 8.x does with PHP_JSON_INVALID_UTF8_IGNORE (the json of 7.4 can be a module of its own, which FPM cannot call; 20.11.2026); its tests not taken (php-src commit 1ecb92f2cdeb235bb10d6c220c9be4a13f527243 (Jakub Zelenka, 26.10.2026, PHP 8.2.36): its escaping of the JSON page)
> - GHSA-658j-r8rw-q6mx (CVE-2026-115560, the PHP security release of 19.11.2026): the session settings not to be changed at run time while session.upload_progress.enabled is on (an Error, as PHP 8.2 and later), the part of the fix Remi Collet's backport leaves out ("Default change only"; his commit of the default off and the reset in GINIT is upstream of this branch) (php-src commit 3f70f66611583bca4ec18385f7f407e2808fa61f (Arnaud Le Blanc, 09.11.2026, PHP 8.2.36): its SESSION_CHECK_UPLOAD_PROGRESS_STATE and the INI handlers it guards; on the decision of aZ, 19.11.2026)

The original PHP README follows.
<!-- freebsd-notes:end -->

# Sources

This is a fork of the official PHP repository which receives backport of security fixes from maintained branches.

This branch is **PHP version 7.4.33** with security fixes (see the NEWS file).

# Binary distributions

Known list of providers using this repository as sources for build of old PHP version with extended security support:

## RPM

### Fedora / RHEL / CentOS / AlmaLinux / RockyLinux

* [Remi's RPM repository](https://rpms.remirepo.net/)

## DEB

### Debian / Ubuntu

* [DEB.SURY.ORG](https://deb.sury.org) - Debian [stable](https://wiki.debian.org/DebianStable) and [oldstable](https://wiki.debian.org/DebianOldStable); Ubuntu [LTS](https://ubuntu.com/about/release-cycle)
* [PHP LTS by Freexian](https://www.freexian.com/lts/php/) - Debian [LTS](https://wiki.debian.org/LTS) and [ELTS](https://wiki.debian.org/LTS/Extended) releases; Ubuntu [LTS](https://ubuntu.com/about/release-cycle) and [ESM](https://ubuntu.com/security/esm) releases

## ZIP

### Windows

* [php-eol-security](https://github.com/Jamalofski/php-eol-security) - unofficial builds for Windows x64 and x86, Thread Safe and NTS
