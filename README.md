# Wheezy Runtime Build

Experimental source pins for building an isolated i386 runtime on Debian Wheezy.

**Status: experimental.** The source-build and release pipeline has passed its
isolated package and APT checks. Do not use these packages on production systems
without application compatibility and deployment testing.
The source submodules are pinned to specific upstream commits. Initialize them with:

```sh
git submodule update --init
```

Build experiments require Docker with i386 support, `curl`, `sha256sum`,
`patchelf` and `dpkg-deb`. The builder downloads the pinned archives of the
bootstrap generators Bison, re2c and Automake; runtime components are compiled
from the submodules. The APT HTTPS method uses the checksum-pinned Debian Wheezy
APT 0.9.7.9+deb7u7 source archive instead. Start an isolated component build with:

```sh
sh scripts/build.sh --component zlib
```

`sh scripts/build.sh` attempts the whole build; it fails rather than producing
packages if a component is missing or fails. `sh scripts/test-packages.sh`
installs generated packages in a disposable container. Build output is under
`out/` and is not committed.

Redis 7.2 is included as the isolated `wr-redis` package. Its server and client
use suffixed executable names and do not install or start a service. Migrating
an existing Redis installation, its configuration and its AOF requires separate
compatibility and recovery testing before deployment.
To package only a Redis component build, set `STAGE` to its output directory and
run `PACKAGE_COMPONENT=redis PACKAGE_OUT=out/debs-redis sh scripts/package.sh`.

The builder uses Debian's historical archive and disables expiry checks for
archived release metadata. It retains APT signature verification and pins the
historically signed Release files and i386 package indexes by SHA-256. Bootstrap
tool archives are checksum-pinned; their checksums have been cross-checked with
independent mirrors, but upstream signatures have not been verified. The scripts aim to make builds
repeatable, but bit-for-bit reproducibility has not been verified.

GitHub Actions signs APT metadata using a dedicated signing key. Releases require
`RELEASE_APPROVED` and a configured signing environment. The experimental archive
is available at https://mitinsany.github.io/wheezy-runtime-build/. APT clients on
Wheezy need specific TLS and key-bootstrap verification before use.
The optional `wr-apt-https` package installs a separate APT method; it does not
replace the system method. To opt in for a command, pass
`-o Dir::Bin::Methods=/usr/lib/wheezy-runtime/apt/methods` to `apt-get`.
Removing the package leaves the system HTTPS method unchanged. Do not disable
signature or `Valid-Until` checks for the runtime archive.
For the initial installation on a host without working HTTPS, obtain the package
and its dependencies on a trusted HTTPS-capable host, verify them against the
signed repository metadata using a separately trusted signing key, and transfer
the verified files. The package itself does not bootstrap repository trust.

To exercise this bootstrap in a disposable Wheezy container, run
`sh scripts/test-bootstrap.sh`. The test downloads the published archive,
uses the checked-in public key and APT's signature checks, installs the HTTPS
method and its dependencies, and updates the index over HTTPS. It does not
configure the host system. It requires Docker, GPG, curl and network access.
Each full publication replaces the APT snapshot with only the latest tested
package set, including all version-locked dependencies. Older builds are not
retained in the published index or download directory. Pages-only updates keep
that current snapshot without rebuilding it.

The PHP source is pinned to 8.6.1. Packages are named `wr-php86` (CLI) and
`wr-apache-php86` (Apache module); the CLI is installed as `php86-wheezy` and
uses `/etc/wheezy-php86`. They do not replace the system PHP executable or
automatically switch the web server. Test application compatibility separately
before switching an existing application from PHP 5.x to PHP 8.6.
The build applies `patches/php-gcc-generic.patch` to select PHP's existing
container-of fallback on GCC versions older than 4.9, which lack C11 `_Generic`.
OPcache is included; only its JIT compiler is disabled for this legacy toolchain.

Upgrading runtime components does not make the underlying OS supported or
secure. PHP 8.6 compatibility with existing applications is a separate concern.
