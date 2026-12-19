<!-- freebsd-notes:start -->
> [!IMPORTANT]
> **This is `azsupport/php-src`, branch `freebsd/8.1`: not an official PHP release.**
>
> PHP 8.1 is end-of-life upstream. This branch is its last official release ([php/php-src](https://github.com/php/php-src), tag `php-8.1.34`) with the security fixes that came after it, as patches of this fork, each with its origin: the commits of php-src, adapted where the old code needs it, and the fixes of the branches that went on with PHP 8.1, Remi Collet's community security backports ([remicollet/php-src-security `PHP-8.1-security-backports`](https://github.com/remicollet/php-src-security/tree/PHP-8.1-security-backports)) among them; plus a few FreeBSD ports patches, for building PHP 8.1 by hand on FreeBSD.
>
> | | |
> |---|---|
> | Upstream | [php/php-src `php-8.1.34`](https://github.com/php/php-src/tree/php-8.1.34) @ `94abff74457e` |
> | PHP version | 8.1.34 (`phpversion()` unchanged); `php -v` adds `(fork: 261219-fbsd-94abff74)` |
> | FreeBSD patches | from freebsd-ports `lang/php81` @ `6002588334a9`: applied and not applied, below |
> | Ready-to-build tarball | [freebsd-8.1-latest](https://github.com/azsupport/php-src/releases/tag/freebsd-8.1-latest): `configure` and parsers are pre-generated, no autoconf/bison/re2c needed |
> | Updated | 19.12.2026 (UTC), automatically by [tools/sync.sh](https://github.com/azsupport/php-src/blob/HEAD/tools/sync.sh) |
>
> **FreeBSD ports patches** from freebsd-ports [`lang/php81` @ `6002588334a9`](https://github.com/freebsd/freebsd-ports/tree/6002588334a9/lang/php81/files):
>
> **Applied** (commit "Apply curated FreeBSD ports patches"):
>
> - `patch-TSRM_TSRM.c` (`TSRM/TSRM.c`): Do not use the Linux aarch64 TLS assembly on FreeBSD (no effect on amd64).
> - `patch-build_Makefile.global` (`build/Makefile.global`): 'make test' does not stop when the egrep that copies the loaded php.ini and the scanned .ini files into tmp-php.ini finds nothing (an empty php.ini, a scan directory without .ini files): BSD make runs the recipe with sh -e.
> - `patch-ext_hash_xxhash_xxhash.h` (`ext/hash/xxhash/xxhash.h`): xxHash on PowerPC with VSX and on s390x: altivec.h and s390intrin.h included with bool, vector and pixel saved and restored (push_macro/pop_macro), as xxHash upstream; no effect on amd64.
> - `patch-sapi_apache2handler_config.m4` (`sapi/apache2handler/config.m4`): 'make install' installs the module without editing httpd.conf (no apxs -a).
> - `patch-sapi_fpm_config.m4` (`sapi/fpm/config.m4`): Report the listen queue via SO_LISTENQLEN; FreeBSD's struct tcp_info lacks the Linux fields.
> - `patch-sapi_fpm_www.conf.in` (`sapi/fpm/www.conf.in`): Document that IPv4-mapped addresses are disabled by default on FreeBSD.
>
> **Not applied:**
>
> - `patch-configure.ac`: three hunks are the ports build layout, which makes php_config.h include ext/php_config.h that only the port's Makefile creates (a hand build fails without it), drops the configure pthreads check and sets the ports' PEAR include_path, and two do not matter here: the nanosleep hunk (libc before librt) would only drop a NEEDED librt.so.1 (librt is part of the base system), and php-src has no include/ for the header hunk to leave out. The port has no ifunc hunk; the fork takes that of lang/php83 (compat-freebsd-ifunc.patch; aZ, 09.11.2026), so configure checks the ifunc and target attributes on FreeBSD too
> - `patch-ext_mysqli_mysqli__api.c`, `patch-ext_mysqli_mysqli__nonapi.c`, `patch-ext_mysqli_mysqli__prop.c`, `patch-ext_mysqli_php__mysqli__structs.h`: ports split packaging of ext/mysqli (built alone with phpize, where the ext/mysqlnd headers are missing); not needed when building from the full source tree
> - `patch-ext_pcre_pcre2lib_sljit_sljitConfigInternal.h`: PowerPC 32-bit, for the copy of PCRE2 that upstream bundles; this fork bundles PCRE2 10.49 instead (freebsd/pcre.conf), whose sljit already leaves out __builtin___clear_cache on every PowerPC (SLJIT_CONFIG_PPC, 32 and 64 bit), so its change is there already
> - `php_fpm.in`: the rc.d script of the port, not a source patch; your own rc.d scripts stay in use
>
> **Build compatibility patches by azsupport** (commit "Apply build compatibility patches"):
>
> - `compat-apache-module-name.patch`: make install puts the Apache module into the modules directory of Apache as libphp81.so instead of libphp.so (every branch of this fork: libphpXY.so), so that the builds of several PHP versions do not overwrite each other. httpd.conf is not changed: the install names the LoadModule line it needs. (azsupport)
> - `compat-c99.patch`: Fix the GNU libiconv check of ext/iconv/config.m4, which calls printf without <stdio.h>: gcc 14 and newer reject the implicit declaration, so the check failed silently and the module said ICONV_IMPL "unknown" with GNU libiconv. As in php-src 8.3 and later. (azsupport; the include as in php-src PHP-8.3 ext/iconv/config.m4)
> - `compat-curl-openssl3.patch`: ext/curl configure: libcurl built with OpenSSL 3 is no longer taken for an old OpenSSL (the check knew only "OpenSSL/1.1"), which defined HAVE_CURL_OLD_OPENSSL, required openssl.pc and linked curl.so with libssl and libcrypto for nothing (the locking callbacks are for ZTS builds of OpenSSL before 1.1). The check program of php-src 8.3 and later, with <stdio.h> for its sscanf. (php-src b222c020bf (GH-13262, 14.02.2024): the check program only)
> - `compat-freebsd-ifunc.patch`: configure checks the ifunc and target function attributes on FreeBSD too, as the official port of PHP 8.3 does, so that PHP picks its SIMD code by the CPU at run time. Upstream 8.1 skips both checks on FreeBSD (PHP bug #77284, FreeBSD 11), and that code ran only where the -march of the build had the instructions: with x86-64-v3 no crc32 with PCLMUL (crc32(), the crc32 hashes), with x86-64-v2 also no base64 with AVX2. PHP 8.4 runs these checks upstream on FreeBSD 12 and later. (freebsd-ports lang/php83/files/patch-configure.ac @ eb0100f974b6, its ifunc hunk only, the same change; lang/php81 has no such hunk, the fork takes that of 8.3 (aZ, 09.11.2026))
> - `compat-opcache-huge-code-pages.patch`: opcache.huge_code_pages works on FreeBSD: the code of PHP goes onto 2 MB pages of physical memory with one mmap of an anonymous largepage shm object (shm_create_largepage(3), FreeBSD 13 and later) over it, read and execute only: never writable, never writable and executable, never absent, also with kern.elf64.allow_wx=0; with no free 2 MB pages nothing changes and nothing is said (a line of the debug level). The FreeBSD code of opcache.so (php-src 6a8260a0, 2018) took the addresses of its own sysctl buffer for those of the program and never moved anything, silently; its move maps the code writable and executable with MAP_FIXED, which FreeBSD with W^X refuses after it has removed the code. An OPcache built into PHP (--enable-opcache-static) uses it too: the swap is safe for the code that runs. configure links the programs of PHP with -z max-page-size=2097152 on FreeBSD/amd64, as php-src does on Linux: they load at a 2 MB boundary, the same blocks of the code are taken at every start, and the block the code ends in, where the executor is, is taken too. (azsupport (aZ, 15.12.2026), the same code as freebsd/patches/8.5/compat-opcache-huge-code-pages.patch; applies with patch -F0 on the Remi Collet branch PHP-8.1-security-backports at 8acdc6cbe21d (PHP 8.1.34))
> - `compat-openssl-legacy-provider.patch`: --with-openssl-legacy-provider of PHP 8.4: load the OpenSSL 3 legacy provider (RC4, Blowfish, DES, RC2, CAST5, MD4 and others) together with the default provider at startup; off by default, no change with OpenSSL 1.1. (php-src PHP-8.4 ext/openssl/config0.m4 and openssl.c (GH-13951, "ext/openssl: Add option to load legacy algorithm provider"), the same code)
>
> **PECL extensions**: not in this tree; each is a port of its own in [azsupport/ports](https://github.com/azsupport/ports) (`<category>/phpXY-<name>`: its version, archive and patches), and [`tools/pecl.sh`](https://github.com/azsupport/php-src/blob/HEAD/tools/pecl.sh) puts those the configure options ask for into `ext/` (then `./buildconf --force`, which needs autoconf).
>
> **Bundled curl** (commit "Bundle curl"), used only with `--with-curl=bundled`:
>
> - curl 8.24.0 ([release tarball](https://github.com/curl/curl/releases/download/curl-8_24_0/curl-8.24.0.tar.xz), SHA-256 `fc2186817a3966cc`) in `ext/curl/libcurl`; patch `curl-8.24.0.patch` (freebsd-ports): FreeBSD ports patch of the curl configure: accept -D in CFLAGS and -l in LDFLAGS, keep the -O flags of CFLAGS (PR 150854, 177401, 180944), and the libraries it needs in `ext/curl/deps`: c-ares 1.34.9, nghttp2 1.71.0, brotli 1.2.1, zstd 1.6.0, libidn2 2.3.8, libpsl 0.23.3, libssh2 1.11.1, with the public suffix list of 30.11.2026 (their upstream release files, [`freebsd/curl-deps.conf`](https://github.com/azsupport/php-src/blob/HEAD/freebsd/curl-deps.conf)). `--with-curl=bundled` builds all of it into PHP, static, with the OpenSSL of the build (3.0 or later, so not FreeBSD 13.x base): no package needed. c-ares resolves names (a lookup that runs into the timeout ends at once); left out: IMAP, POP3, SMTP, WebSocket, NTLM, DICT, Gopher, IPFS, MQTT, RTSP, Telnet, TFTP, LDAP, GSSAPI; SCP and SFTP with libssh2. Plain `--with-curl` still takes the libcurl of the system.
>
> **Bundled PCRE** (commit "Bundle PCRE"):
>
> - PCRE2 10.49 ([release tarball](https://github.com/PCRE2Project/pcre2/releases/download/pcre2-10.49/pcre2-10.49.tar.bz2), SHA-256 `53c156e1ba416a20`, the same as in freebsd-ports `devel/pcre2`) in `ext/pcre/pcre2lib` instead of the copy upstream bundles; every function of it is renamed to `php_pcre*` (`main/php_compat.h`), so a PCRE library that another module loads into the same process (the libpcre2 of Apache) stays separate; `tests-8.1.patch`: ext/pcre tests that print messages of the library: the wording of PCRE2 10.37+ ("atomic assertion expected", the offset after the character) as well as the old one, as php-src has them since 8.1 and 8.3. `--with-external-pcre` still takes the library of the system.
>
> **Build options of this fork** (commit "Add the build options of this fork"), off unless given to configure:
>
> - `--enable-opcache-static`: OPcache built into PHP instead of opcache.so, as PHP 8.5 always does: the module registers the zend_extension in its MINIT, and the startup of the zend_extension registers the INI entries after its globals, in the order opcache.so has. No zend_extension line is needed; zend_extension=opcache.so is skipped quietly, also when an old opcache.so is still in extension_dir. Without the option opcache.so is built as before. Not with ZTS and the JIT: before PHP 8.5 the JIT reaches thread-local data in a way that works only from opcache.so, so configure stops (add --disable-opcache-jit, or build opcache.so). With OPcache built in, opcache.huge_code_pages works on FreeBSD 13 and later as with opcache.so (compat-opcache-huge-code-pages.patch: its swap of the mapping is safe for the code that runs); elsewhere it is ignored with one warning at startup (ini_get and phpinfo still show the configured value), since the move of php-src before 8.5 would remap the remapping code too and crash.
> - `--disable-extension-loading`: PHP loads no extensions at run time: extension= and zend_extension= lines, dl() and php -z are refused with a warning that names the file, a line for an extension that is built in (extension=mysqli) is skipped quietly, phpinfo() shows "Dynamic Library Support: disabled", and configure stops when an extension would be built as .so (OPcache: --enable-opcache-static). Without the option nothing changes.
> - `PHP_BUILD_PROVIDER=<text> in the environment of configure`: in the HTML of phpinfo() each https:// address in the row "Build Provider" (PHP_BUILD_PROVIDER of configure) is a link; as text, and without an address, the row is that of upstream. Without the variable there is no row, as before.
>
> The upstream `.github/` CI configuration is removed so that php-src CI does not
> run in this fork. Provided as is, without warranty, by [aZBSD.com](https://azbsd.com) and [aZsupport.com](https://azsupport.com).

> [!NOTE]
> **Security fixes after the release** (commit "Backport security fixes"): PHP 8.1 is end-of-life upstream, and these are the fixes that came after `php-8.1.34`, 63 patches `freebsd/patches/8.1/backport-NNN-*.patch` from php-src and the branches that went on with PHP 8.1, Remi Collet's community security backports ([remicollet/php-src-security `PHP-8.1-security-backports`](https://github.com/remicollet/php-src-security/tree/PHP-8.1-security-backports)) among them, each with its origin:
>
> - `001`: GHSA-85c2-q967-79q5 (CVE-2026-6722): [soap] Fix stale SOAP_GLOBAL(ref_map) pointer with Apache Map (php-src commit aee3b3ac9b816b0def1c462695b483b49a83148e (Ilija Tovilo, 06.05.2026, PHP-8.2))
> - `002`: GHSA-m33r-qmcv-p97q (CVE-2026-7261): [soap] Fix use-after-free after header parsing failure with SOAP_PERSISTENCE_SESSION (php-src commit db2a7f9348fd5dda5fd162061786a664c417bf5b (Ilija Tovilo, 06.05.2026, PHP-8.2))
> - `003`: GHSA-hmxp-6pc4-f3vv (CVE-2026-7262): [soap] Fix broken Apache map value NULL check (php-src commit 79551ab8b1a97760c739e372f9bc359619f3554d (Ilija Tovilo, 06.05.2026, PHP-8.2))
> - `004`: GHSA-7qg2-v9fj-4mwv (CVE-2026-6735): [fpm] XSS within status endpoint (php-src commit 99a5ad7441de9914246c7863adb6997396008b9d (Jakub Zelenka, 06.05.2026, PHP-8.2))
> - `005`: GHSA-wm6j-2649-pv75 (CVE-2026-7259): [mbstring] Fix null pointer dereference in php_mb_check_encoding() via mb_ereg_search_init() (php-src commit 79a054eae016c56409432e69aebc8ca908a88838 (vi3tL0u1s, 06.05.2026, PHP-8.2))
> - `006`: GHSA-96wq-48vp-hh57 (CVE-2026-7568): [metaphone] Fix signed integer overflow of char array offset (php-src commits 47def8ce1db1fdbffcfc1f5bb11877a0e22d4b32 (Tim Düsterhus, 06.05.2026, PHP-8.2), fee84dd8c7699e4e7f9b2e864a393ee5a372f974 (Ilija Tovilo, 06.05.2026, PHP-8.2))
> - `007`: GHSA-w476-322c-wpvm (CVE-2025-14179): [pdo_firebird] Fix SQL injection via NUL bytes in quoted strings (php-src commit 3f40b65323dd1b85e9bab6878237d3867e449d5c (Saki Takamachi, 06.05.2026, PHP-8.2))
> - `008`: GHSA-m8rr-4c36-8gq4 (CVE-2026-7258): Consistently pass unsigned char to ctype.h functions (php-src commit a38418777f65780d9d622197677e90567690fc07 (Ilija Tovilo, 06.05.2026, PHP-8.2), adapted to PHP 8.1 by Remi Collet and Jamal Tantaoui in remicollet/php-src-security PHP-8.1-security-backports (07e5a92633, 6885fe9592))
> - `009`: GH-22186: ext/openssl: openssl_encrypt() zend mm heap overflow on AES-WRAP-PAD mode (php-src commit cbc0489126a7682796aad1e5fb4e51de74af162c (David Carlier, 30.06.2026, PHP-8.2))
> - `010`: CVE-2026-9672: the GIF LZW decoder of the bundled libgd (the libgd patch for CVE-2026-9672) (php-src commit fcd691b377d02285740744bee17c0f298be227d5 (Ilija Tovilo, 28.07.2026, PHP-8.2))
> - `011`: GHSA-7qpv-r5mr-78m4 (CVE-2026-17543): Fix SQL injection in ext-pgsql via E'...' backslash breakout (php-src commit ab048bd83b578119cf81b456526d50498421d617 (Ilija Tovilo, 28.07.2026, PHP-8.2))
> - `012`: GHSA-vc5h-9ppw-p5f3 (CVE-2026-7260): phar: a tar archive with circular symbolic links crashed; left out: circular_symlinks.tar, circular_symlinks_long.tar, circular_symlinks_rho.tar, binary, which a patch cannot carry, and the test that needs it (ghsa-vc5h-9ppw-p5f3-symlink-circular.phpt) (php-src commit 2e0fa0a44441d74bf8cc4e1ce1c8af9cd4209f52 (Jakub Zelenka, 28.07.2026, PHP-8.2))
> - `013`: GH-22643: Fix leak on double DatePeriod::__construct() call (php-src commit 2d86f8cf489ea5410edd19d301c1aefe330599ab (Ilija Tovilo, 15.07.2026, PHP-8.2))
> - `014`: GHSA-88hq-2827-7pg6 (CVE-2026-92842): Fix heap-buffer-overflow in convert stream filters with NUL in line-break-chars (php-src commit b4e3397ec8f4f647e6e019dbf79870fc2f14ba78 (geeknik, 18.09.2026, PHP-8.2))
> - `015`: GHSA-62xp-839h-2637 (CVE-2026-91768): FastCGI allowed_clients compared only 96 bits of IPv6 addresses; its tests adapted to PHP 8.1 in the branch of Remi Collet (php-src commit dcdfcf86fcf7f42fa98dd3d000f310ebdad41965 (Alexandre Daubois, 18.09.2026, PHP-8.2); and remicollet/php-src-security PHP-8.1-security-backports commit ab2683b369 (Remi Collet, 01.10.2026))
> - `016`: GHSA-vvx9-73fr-5jjx (CVE-2026-91769): Do not fall back to CN if the cert has a service ID (php-src commit 0bb308eb4cf699e707efbcf97ffb70e46a176be7 (Jakub Zelenka, 18.09.2026, PHP-8.2))
> - `017`: GHSA-xr7j-rvgx-xq5p (CVE-2026-91767): OOB read in php_openssl_matches_wildcard_name() (php-src commit 78cc82b37a340840c6fbff676f513eb4e3d96533 (Jakub Zelenka, 18.09.2026, PHP-8.2))
> - `018`: GHSA-r6x9-5r99-36j7 (CVE-2025-1218): Various packet overreads in mysqlnd wireprotocol (php-src commit 114dbb74368e6a6cd6e48ddb4a76dbe8728b84e2 (Jakub Zelenka, 18.09.2026, PHP-8.2))
> - `019`: GHSA-fpwc-w8rq-cr92 (CVE-2026-91766): Strip credentials from user headers on cross-origin redirects (php-src commit 5af9465ca890be679033d5fb0dc89b6ea071326b (Alexandre Daubois, 18.09.2026, PHP-8.2))
> - `020`: GHSA-rgrp-mwpx-f6rm (CVE-2026-91765): Unbounded recursion in ext/soap XML parsing and decoding (php-src commits 3655b79c7bfa90db004d75a3b282ed0f538f4836 (Alexandre Daubois, 18.09.2026, PHP-8.2), 1b8d390d73b45cd687021197fec99ad4c8f9eb21 (Ilija Tovilo, 25.09.2026, PHP-8.2))
> - `021`: GHSA-cj93-vc83-wgqv (CVE-2025-14181): SOAP client: the sizes of a chunked HTTP response and of the location of a redirect computed without integer overflow and bounded (heap buffer overflow) (php-src commits 3aedde06bc329f139de811dc66244ec26c96820c (Jakub Zelenka, 18.09.2026, PHP-8.2), b11bd1d9390bb203684e3d4aa5e1104ea842de6f (Nora Dossche, 18.09.2026, PHP-8.2))
> - `022`: GHSA-j3wh-g957-2m85 (CVE-2026-6103): Phar tar entry injection (php-src commit 0994e2e887cd993866b5e4d7dba2fade5caeefec (Jakub Zelenka, 18.09.2026, PHP-8.2))
> - `023`: GHSA-9f67-6fw4-hpfp (CVE-2026-17545): Windows: the reserved device names (CON, NUL, COM1, ...) refused as a component of a path in file system functions (php-src commit f785c3f6ce2917c20529c12da80e20f9e1c5e493 (Shivam Mathur, 18.09.2026, PHP-8.2))
> - `024`: GHSA-ch8v-r6jh-4vvr: Encode 0xFF in FILTER_SANITIZE_ENCODED (php-src commit 7ac9700d0d46a7b96e72e330efd295a3332124b0 (Ilia Alshanetsky, 18.09.2026, PHP-8.2))
> - `025`: GH-23467 (GHSA-7875-c8px-7q5f, CVE-2026-93682): [http] Fix out-of-bounds read on empty Location header (php-src commits 547566f17a12b4900efb69a7cf8cd325d00613a2 (Ilia Alshanetsky, 18.09.2026, PHP-8.2), 64664758cd8ee5928acf25b3f9ae11c7571c1b39 (Jordi Kroon, 18.09.2026, PHP-8.2))
> - `026`: GHSA-w8hw-w9fx-j79w, GHSA-6wmf-4rv5-p3rp (CVE-2026-109618, CVE-2026-109619): Avoid state corruption via bailout; its tests adapted to PHP 8.1 in the branch of Remi Collet (php-src commit 1d7dec178a094e6e75b229ce22754045f8c6070a (Arnaud Le Blanc, 18.10.2026, PHP-8.1-CVE-2026-109618-109619); and remicollet/php-src-security PHP-8.1-security-backports commit f6fb4db398 (Remi Collet, 29.10.2026))
> - `027`: GH-23497: mysqlnd: the message of an OK packet read past the body of the packet; rejected now (php-src commit 9e5cf96095ca54543c68787092cc28fcc4bc534d (Ilia Alshanetsky, 30.08.2026, PHP-8.4), adapted to PHP 8.1 by Ondřej Surý in remicollet/php-src-security PHP-8.1-security-backports (35ba0e10f9))
> - `028`: GHSA-q23r-hr55-xmpg (CVE-2026-15353): Out-of-bounds read on empty SOAP-ENC:arraySize (php-src commit 382d24948058d1d586ea48c549a65eb41ac531c6 (Alexandre Daubois, 19.11.2026, PHP-8.2))
> - `029`: GHSA-68fq-fh7h-f8gr (CVE-2026-128090): Refuse keyless phar signature when .pubkey exists (php-src commit db90b7ba0db7f6568c61c4eb1c4c22968bfab575 (Alexandre Daubois, 19.11.2026, PHP-8.2))
> - `030`: GHSA-5j3f-64r7-f564 (CVE-2026-129538): PATH_INFO underflow in CGI init_request_info() (php-src commit 1e109bfbd2f80367882f9866dbc6aa8088f0551f (Jakub Zelenka, 19.11.2026, PHP-8.2))
> - `031`: GHSA-3mg3-cr28-46gc (CVE-2026-129292): FPM XSS within status endpoint via user and script (php-src commit 37abd0a7f7b444ad8f9fb1b5c7993488b1cf5fb3 (Jakub Zelenka, 19.11.2026, PHP-8.2))
> - `032`: GHSA-qc49-hpvq-g2w6 (CVE-2026-129289): Drain unread request bodies (php-src commit c7a30157f6593f6e97fa2ebcec2df9ba2c2c4bff (Jakub Zelenka, 19.11.2026, PHP-8.2))
> - `033`: GHSA-4646-p932-gw34 (CVE-2026-129506): Keep SOAP DTD alive during cleanup (php-src commit 13a0f8c8c1634d80de1a42016390b1bc3bd6e470 (Jakub Zelenka, 19.11.2026, PHP-8.2))
> - `034`: GHSA-gr4f-wgx5-jpfv (CVE-2026-129496): DATEG(tzcache) use-after-free; its tests adapted to PHP 8.1 in the branch of Remi Collet (php-src commit cb20015e045508ed6642ab7d72858270f9224d64 (Ilija Tovilo, 19.11.2026, PHP-8.2); and remicollet/php-src-security PHP-8.1-security-backports commit 7ca76f32a7 (Ondřej Surý, 17.11.2026))
> - `035`: GHSA-fm2m-fjf5-v3cp (CVE-2026-126714): RCE via corrupted session file (php-src commit e2d3cee9ad4b0b739f4a8ebe6a69c938399b7da6 (Ilija Tovilo, 19.11.2026, PHP-8.2))
> - `036`: GHSA-658j-r8rw-q6mx (CVE-2026-115560): session.upload_progress.enabled is off by default (php-src commit 548bd27949b00bfe01ff38d692dae99cf904b281 (Arnaud Le Blanc, 19.11.2026, PHP-8.2), adapted to PHP 8.1 by Ondřej Surý in remicollet/php-src-security PHP-8.1-security-backports (5a80b303fc))
> - `037`: GHSA-f6gg-rchx-xw8j (CVE-2026-128064): Mixed case HTTPS and FTPS (php-src commit 9c0b44ffd6631cea9906db32deca945bcbc93361 (Jakub Zelenka, 19.11.2026, PHP-8.2))
> - `038`: GHSA-mmf9-xm3v-hg2x (CVE-2026-127960): Quadratic folded header concatenation (php-src commit 7b2a39410308db2c5db21cfe51920a54d2682324 (Jakub Zelenka, 19.11.2026, PHP-8.2))
> - `039`: GHSA-jm4m-qfqx-967m, GH-24046 (CVE-2026-129291): FPM worker stdio pipe fd closed twice; its tests adapted to PHP 8.1 in the branch of Remi Collet (php-src commit 13c4db2987098737278ef78849bb791866021c3c (Ian P. Christian, 19.11.2026, PHP-8.2); and remicollet/php-src-security PHP-8.1-security-backports commit 8465347277 (Ondřej Surý, 17.11.2026))
> - `040`: GH-25628, GH-25605: ext/soap: fix DTD node being matched as an element (php-src commit 7d0baa8ae035620eee1b1f6187b3668cbfa3ac62 (Jakub Zelenka, 30.11.2026, PHP-8.2))
> - `041`: GH-25743: php.ini-development and php.ini-production: session.upload_progress.enabled is Off by default since the fix of GHSA-658j-r8rw-q6mx, and the comments of the templates say so (the session settings can not change at runtime while it is On) (php-src commit f3e0496e5afa6887cad28a65fc5ba66f2742dcbd (Kamil Tekiela, 26.11.2026, PHP-8.2), adapted to PHP 8.1 by Remi Collet in remicollet/php-src-security PHP-8.1-security-backports (cfbdb83950))
> - `042`: GHSA-r6x9-5r99-36j7 (CVE-2025-1218): the tests of the fix: no race between the fake MySQL server and the client at the end of a test (tests only) (php-src commit 42f792f4f0f7e2b1e8f080e18074e9445378300b (Ilija Tovilo, 30.11.2026, PHP-8.2))
> - `043`: GH-25747: the tests of GHSA-r6x9-5r99-36j7 with the changes of their review: the scenarios of the fake MySQL server and the tests (tests only) (php-src commit 0f34db4b32a0b274a3f0f51f5d9b669ed8aec856 (Ilija Tovilo, 30.11.2026, PHP-8.2))
> - `044`: Zend tests: the arginfo and zpp mismatch test skips syslog() (tests only) (php-src commit 8c0cf4079d8ae1f3a638a3f561686cef82f3a46f (Jakub Zelenka, 13.12.2026, PHP-8.2))
> - `045`: GHSA-626f-5vcj-8h2p (CVE-2024-8928): Request temp files left on disk when the request ends abnormally (php-src commit 6f0dc94024190d69b7281c4f0d6b1891c7547a61 (Alexandre Daubois, 17.12.2026, PHP-8.2), adapted to PHP 8.1 by Remi Collet in remicollet/php-src-security PHP-8.1-security-backports (e52363658d))
> - `046`: GHSA-8w5p-3fr7-83xp, GHSA-m3cg-vcm6-v2vc (CVE-2026-128988, CVE-2026-150185): escapeshellcmd(), escapeshellarg(), exec() and proc_open() with a legacy multibyte charset: a byte that ends a multibyte character can no longer slip past the escaping (command injection), and no multibyte state stays from one call to the next (a hang under ZTS) (php-src commit 7c60ed3bb20058b5e88c2d2401ef97d4da2de538 (Jakub Zelenka, 17.12.2026, PHP-8.2))
> - `047`: GHSA-jh9v-8282-q3w8 (CVE-2026-151112): Truncate Firebird BLOBs to the bytes actually read; left out: ghsa-jh9v-8282-q3w8-001.data, ghsa-jh9v-8282-q3w8-002.data, binary, which a patch cannot carry, and the test that needs it (ghsa-jh9v-8282-q3w8-001.phpt, ghsa-jh9v-8282-q3w8-002.phpt) (php-src commit 46042d444e760438a5c2f5a1051ea1ef47d30ae5 (Alexandre Daubois, 17.12.2026, PHP-8.2))
> - `048`: GHSA-q8fm-p8fx-h6r6 (CVE-2026-150387): FPM XSS in status.html via innerHTML (php-src commit 14891217566016b4a52ab15eda602ee18c013610 (Jakub Zelenka, 17.12.2026, PHP-8.2))
> - `049`: GHSA-m3cq-rxj5-32q9 (CVE-2026-151055): Reject self-referential schema attribute ref fix-up (php-src commit 12f967b634d4d17afe2d2d95f2d7e6a12f49a4d0 (Alexandre Daubois, 17.12.2026, PHP-8.2))
> - `050`: GH-23600: SOAP: a schema group or attributeGroup that refers to itself is rejected in the fix-up (an unbounded recursion) (php-src commit e7087be1c367c2d5cffa9477557cd63e1e893fc1 (Ilia Alshanetsky, 17.12.2026, PHP-8.2))
> - `051`: GHSA-2j6r-mvv5-p6pf (CVE-2026-151056): Unbounded recursion in ext/soap schema group and attributeGroup fix-up (php-src commit 76dfbba2f65cad98ee6d71c788d64f49d1a53d32 (Alexandre Daubois, 17.12.2026, PHP-8.2))
> - `052`: GHSA-2cjx-4p9f-p5vq (CVE-2026-150739): DateTimeZone::getTransitions(): the transitions after the last one of the table start from the year asked for, not from the last transition (a loop up to PHP_INT_MAX: denial of service) (php-src commit 192115f55f4bf40a93753db489d109facad8951e (Derick Rethans, 17.12.2026, PHP-8.2), adapted to PHP 8.1 by Remi Collet in remicollet/php-src-security PHP-8.1-security-backports (45b409b1a2))
> - `053`: the test framework of apache2handler (the tests run a real Apache with the module), which the tests of GHSA-6mvj-rw88-vq2q and GHSA-q3c8-9r63-7m6r use (tests only) (php-src commit a6c12ee56389099ba1439d81564f8cee8b51e2c8 (Jakub Zelenka, 17.12.2026, PHP-8.2))
> - `054`: GHSA-6mvj-rw88-vq2q (CVE-2026-151113): Defer Apache ErrorDocument reentry (php-src commit 4d95c49ba648dcf4277ec772173cddad7e66d9f1 (Jakub Zelenka, 17.12.2026, PHP-8.2))
> - `055`: GHSA-q3c8-9r63-7m6r (CVE-2026-150630): Stop Apache request after include bailout (php-src commit cebb1f92c0fd9cff782dc09bbed7a29b3b62fe48 (Jakub Zelenka, 17.12.2026, PHP-8.2))
> - `056`: GHSA-8mvj-9vcm-2r68 (CVE-2026-150728): Validate the session ID before building a files handler path (php-src commit 8d80d694ebabd677e3fe66cf14626931e5901751 (Alexandre Daubois, 17.12.2026, PHP-8.2), adapted to PHP 8.1 by Remi Collet in remicollet/php-src-security PHP-8.1-security-backports (83031fe133))
> - `057`: GH-16393: JIT: the trigger of a function compiled on its first call is saved and restored around its compilation (an assertion failure; the fix of GHSA-72xx-jh52-448m needs it) (php-src commit bf786d0d28fc6e6bb068e8e1beb369c6e86f346a (Dmitry Stogov, 15.10.2024, PHP-8.2))
> - `058`: GHSA-72xx-jh52-448m (CVE-2026-150691): JIT, the infos of the functions that a compilation killed by a timeout or a signal left behind are reset, so that the next compilation does not use them (memory corruption) (php-src commit 022e9c4aa608356ac45c85b6bc24beebf2a1b5de (Kévin Dunglas, 17.12.2026, PHP-8.2))
> - `059`: GHSA-2pc2-jj6q-5rph (CVE-2026-151070): SQL injection with gb18030 in mysqlnd escaping (php-src commit af41f331a239ea5db1c2a2c0de2a37c876e81103 (武田 憲太郎, 17.12.2026, PHP-8.2))
> - `060`: GHSA-588p-2r25-9crr (CVE-2026-151083): Heap over-reads in mysqlnd packet parsers (php-src commit b2563a1de2c0fccaefa057180ab0646017af4215 (Kamil Tekiela, 17.12.2026, PHP-8.2))
> - `061`: Zend memory manager: the test of an allocation at the memory limit that succeeds when zend_mm_gc() frees a chunk; the regression its php-src commit fixes came with a change of 8.2 that 8.1 lacks, so only the test is taken (tests only) (php-src commit 92ec0c94c1e628c43834fdd46ce66e0f282396e3 (Arnaud Le Blanc, 17.12.2026, PHP-8.2), adapted to PHP 8.1 by Remi Collet in remicollet/php-src-security PHP-8.1-security-backports (7db29602bd))
> - `062`: GHSA-846w-7xwm-8x7c (CVE-2026-150690), GH-24319: OPcache, an entry of the shared hash is published and made indirect atomically, so that a worker no longer sees one half written (a type confusion that crashes workers) (php-src commit d3068baa9a0aadd0f58c5b467bb3df33e3a54b66 (Levi Morrison, 17.12.2026, PHP-8.2), adapted to PHP 8.1 by Remi Collet in remicollet/php-src-security PHP-8.1-security-backports (9fe7055b7b))
> - `063`: GH-14499: rfc1867: SG(rfc1867_uploaded_files) is NULL after it is freed, so that the cleanup of GHSA-626f-5vcj-8h2p does not free it twice (php-src commit c47d357db57d312b12b5a1645b61bab848163b82 (Kévin Dunglas, 10.06.2024, PHP-8.2), adapted to PHP 8.1 by Remi Collet in remicollet/php-src-security PHP-8.1-security-backports (5b619c2412))
>
> **Further security fixes** (the same commit), from php-src, the distributions and azsupport, each with its origin:
>
> - php-fpm: the status page and fpm_get_status() under load failed with "scoreboard: failed to lock (already locked)" while a worker updated the scoreboard, as readers and writers took one spin lock and a reader did not wait (GH-13437); a reader count and a writer flag now, the readers waiting for the writer and the writers for the readers, with a limit of retries for a crashed one (php-src commit 3490ac0cb31f88a9d1b1cb1fba7de31aa99cb980 (Jakub Zelenka, 07.09.2024, PHP 8.3.16), the commit of upstream that Ubuntu took in place of its first backport for 8.3.6 (noble, fix-fpm-scoreboard.patch, LP #2130569 and #2144556: the first one crashed php-fpm))
> - gd: imagefontwidth(), imagefontheight(), imagestring(), imagestringup(), imagechar() and imagecharup() with a font of imageloadfont() (a GdFont object) left the integer of the font uninitialised, which the font of the object was looked up with too: undefined behaviour, a wrong font with clang 14 and later at -Os (GH-13082); both initialised now (php-src commits 1e464e5b55f81b7fb9476a55f481fe1d2a25d6d9 and df85c2556e2217c1bec0fa371f58e20266ffbb28 (Niels Dossche, 09.01.2024 and 13.01.2024, PHP 8.2.15), as MacPorts carries them for php81 (lang/php/files/patch-php81-ext-gd.diff); their test needs a binary font file, which a patch cannot carry: left out)
> - mysqlnd, the greeting of the server: the 0x0 after the 12 bytes of the second part of the scramble has to be in the packet too. The fix of php-src for GHSA-588p-2r25-9crr (CVE-2026-151083) checks the 12 bytes, which ends the over-read; a greeting that ends right after them, without the 0x0, it takes for one of a 4.1 to 5.1 server and goes on. MySQL and MariaDB always end the scramble with 0x0, so here such a greeting fails as too short, as the bound of php-src pull request 26018 has it. Two tests for the fake MySQL server, their scenarios in ext/mysqli/tests/fake_server.inc: a greeting that ends inside the 12 bytes and one without the 0x0 after them (azsupport: over the fix of php-src b7fee457cb1d1faa5eaf301f0ba3120ac010ebdb (Kamil Tekiela, 06.11.2026, PHP-8.2, in PHP 8.2.37, 8.3.38, 8.4.29, 8.5.14 and 8.6.1 of 17.12.2026; here: the patch backport-060-ghsa-588p-2r25-9crr-mysqlnd.patch of the series of this branch, the commit as it is (Remi Collet's 5f6f785345a8 has the same diff)), which checks the 12 bytes: our bound counts the 0x0 after them too (our check of PHP 5.6, backport-mysqlnd-overread.patch, 22.10.2026 to 04.12.2026, with its test and scenario; the bound of php-src pull request 26018, Ian Mattas, 02.12.2026, open, not merged); made again over it on 19.12.2026 and checked with patch -F0 on PHP 8.1.34 with the series of this branch up to backport-063)
> - ext/xml with libxml2 2.13 and later (that of azsupport is 2.15): _get_entity() of compat.c waited for parser states that libxml2 2.13 no longer sets, so the entities in attribute and entity values went to the default handler as text, data that is not in the document (<a hint="x&apos;y"> gave an extra ' to the character data handler; GH-14834, PEAR could not read its package.xml): only in the content of elements now (php-src commit 67259e451d5d58b4842776c5696a66d74e157609 (Niels Dossche, 05.07.2024, PHP 8.2.22), as pkgsrc carries it for lang/php74 and lang/php81 (patches/patch-ext_xml_compat.c) and MacPorts for php74, with its test (the SKIPIF of 8.1))
> - php_zip_pcre() (addPattern()) freed only the current name when a path was too long and returned, leaking the rest of the list (PHP 8.4.23, not in this branch); its tests taken (php-src commit c4d4ceab2dc60f14322016bdc20a8fb9bd5d5a17 (ndossche, 06.06.2026, PHP 8.4.23))
> - getFromName() and getFromIndex() did not close the entry when zip_fread() failed or read nothing (PHP 8.4.23, not in this branch); its tests taken (php-src commit 17f67529fd797da80176fbf5a591e89bf974434b (ndossche, 06.06.2026, PHP 8.4.23))
> - GH-21705: getFromIndex() with ZipArchive::FL_UNCHANGED stated the current entry instead of the original, so it read the wrong length of a changed entry (PHP 8.4.24, not in this branch); its tests taken (php-src commit bc3a7c7b175eccba23d215054ad871c0a8208c26 (Weilin Du, 03.07.2026, PHP 8.4.24))
> - GH-22649: setting the inherited comment of an entry again after the entry was overwritten used a comment libzip had freed (a use-after-free in PHP_ZIP_SET_FILE_COMMENT) (PHP 8.4.24, not in this branch); its tests taken (php-src commit ebed41a03b8b1f9135874d9aac1320d17eb37e95 (Weilin Du, 10.07.2026, PHP 8.4.24))
> - GH-23108: addGlob() and addPattern() without options stored the entries uncompressed and failed on an existing name instead of replacing it, the defaults being applied only with an options array (PHP 8.4.25, not in this branch); here zip_options was not initialized at all without an options array (remove_path and add_path read from the stack): the defaults are set at its declaration, the memset and defaults of php_zip_parse_options() dropped; its tests taken (php-src commit 8d5b0d6fb4a9e6175f6a7e636d3e9f5c0ace7862 (David Carlier, 08.08.2026, PHP 8.4.25))
> - GH-17787: a stream of getStream() borrows the zip_t of the archive; freeing the ZipArchive while the stream was open closed the archive under it (a short read, the pending changes lost); the stream keeps the archive alive now (PHP 8.4.26, not in this branch); brought onto getStream() and php_stream_zip_open() of 8.1, which has no getStreamIndex() and getStreamName(); its test with getStream() only; its tests taken (php-src commit 5a326b9a432a8d7df6f814692391bbda15eeff4c (Eyüp Can Akman, 14.08.2026, PHP 8.4.26))
> - GH-23240: extractTo() took a failed read (the CRC error of a corrupted entry) for success and wrote the corrupt data, and getFromName() and getFromIndex() never read up to the CRC check and returned such data silently; read errors fail with a warning now (PHP 8.4.26, not in this branch); the n of php_zip_get_from() is an int here: zip_int64_t now; its tests taken (php-src commit 2a2b337392a1e8d522026b3441360692db373192 (David Carlier, 13.08.2026, PHP 8.4.26))
> - phpinfo() reported the AES-128 support for AES-192 and AES-256 (PHP 8.4.26, not in this branch); its tests taken (php-src commit d9c58ee8a2270b4c139a40001d75d31bd197217e (Weilin Du, 17.08.2026, PHP 8.4.26))
> - GH-23276: with the stream keeping the archive alive, a ZipArchive subclass holding its own stream was a cycle the GC could not collect; the native state of the archive (zip_t, callbacks) is a refcounted object of its own now, which the streams keep (PHP 8.4.26, not in this branch); brought onto php_zip_add_file(), php_zip_add_from_pattern(), the callback registration and the stream opener of 8.1 by hand (8.1 has no clearError()); its tests taken (php-src commit f49b94e96b01caa6a918096efeddc9b845d8738f (Weilin Du, 25.08.2026, PHP 8.4.26))
> - getNameIndex() cast the index to int, so an index past 2^32 wrapped and named another entry (PHP 8.4.26, not in this branch); its tests taken (php-src commit 473a7e04515f19612ade59e489671e5d49a0fab4 (David Carlier, 29.08.2026, PHP 8.4.26))
> - GH-23511: fstat() of a zip:// stream succeeded with an empty stat when the archive could not be opened (PHP 8.4.26, not in this branch); its tests taken (php-src commit 614afe7b09fd37c57f71a02fecfac33191ea141a (David Carlier, 29.08.2026, PHP 8.4.26))
> - extractTo() with an array of names that is not a list skipped the names whose key was not an index below the count (PHP 8.4.27, not in this branch); php_zip_extract_file() has no index argument here; its tests taken (php-src commit 214ed7eb93c181cc6f53dc3a4de2d72a38776b5a (David Carlier, 10.09.2026, PHP 8.4.27))
> - GH-23747: close() or open() called from a progress or cancel callback ran a nested zip_close() and freed the archive the outer zip_close() still used (a use-after-free); they throw meanwhile now (PHP 8.4.27, not in this branch); its tests taken (php-src commit 132403de39604a7e7a3fb04276dde54d6326c9aa (David Carlier, 18.09.2026, PHP 8.4.27))
> - GH-23779: a ZipArchive destroyed without close() while its progress or cancel callback ran nested zip_close() and freed the archive in use (a use-after-free); no new stream while closing, no callback destructors after the engine shutdown (PHP 8.4.28, not in this branch); the guard of getStream() of 8.1; its test without getStreamIndex() and getStreamName(); its tests taken (php-src commit 303e6aa82f2834a3c0d49a23824611d88f1e88c3 (jvoisin, 19.09.2026, PHP 8.4.28))
> - GH-24025: a progress or cancel callback could delete or unchange entries inside zip_close() after libzip had fixed its list (a use-after-free of a dirent) or change the archive with the changes dropped; every mutator throws "Already being closed" then (PHP 8.4.28, not in this branch); the checks placed by hand as upstream, without setArchiveFlag() (8.3 and later), also in its test; its tests taken (php-src commit acd5fe8b6ad8bed362344d3324ba0318429ee3a1 (Ilia Alshanetsky, 24.09.2026, PHP 8.4.28))
> - GH-21698: addGlob() did not free the glob() result when no file matched or open_basedir refused the match (PHP 8.4.21, not in this branch); with the array_init() of the no-match return here; its test expects NULL, which addGlob() returns here when open_basedir refuses the match; its tests taken (php-src commit 391ec277d5497dc0a801fd193905d021f1fb34a0 (David Carlier, 10.04.2026, PHP 8.4.21))
> - GHSA-658j-r8rw-q6mx (CVE-2026-115560, the PHP security release of 19.11.2026): the session settings not to be changed at run time while session.upload_progress.enabled is on (an Error, as PHP 8.2 and later), the part of the fix Remi Collet's backport leaves out ("Default change only"; his commit of the default off and the reset in GINIT is upstream of this branch), with its test (php-src commit 3f70f66611583bca4ec18385f7f407e2808fa61f (Arnaud Le Blanc, 09.11.2026, PHP 8.2.36): its SESSION_CHECK_UPLOAD_PROGRESS_STATE and the INI handlers it guards; on the decision of aZ, 19.11.2026)

The original PHP README follows.
<!-- freebsd-notes:end -->

<div align="center">
    <a href="https://php.net">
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

[![Build status](https://travis-ci.com/php/php-src.svg?branch=master)](https://travis-ci.com/php/php-src)
[![Build Status](https://dev.azure.com/phpazuredevops/php/_apis/build/status/php.php-src?branchName=master)](https://dev.azure.com/phpazuredevops/php/_build/latest?definitionId=1&branchName=master)
[![Fuzzing Status](https://oss-fuzz-build-logs.storage.googleapis.com/badges/php.svg)](https://bugs.chromium.org/p/oss-fuzz/issues/list?sort=-opened&can=1&q=proj:php)

## Documentation

The PHP manual is available at [php.net/docs](https://php.net/docs).

## Installation

### Prebuilt packages and binaries

Prebuilt packages and binaries can be used to get up and running fast with PHP.

For Windows, the PHP binaries can be obtained from
[windows.php.net](https://windows.php.net). After extracting the archive the
`*.exe` files are ready to use.

For other systems, see the [installation chapter](https://php.net/install).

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
- [Mailinglist rules](/docs/mailinglist-rules.md)
- [PHP release process](/docs/release-process.md)

## Credits

For the list of people who've put work into PHP, please see the
[PHP credits page](https://php.net/credits.php).
