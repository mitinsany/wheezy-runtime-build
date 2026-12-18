#!/bin/sh
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
grep -q 'php-8.6.1' "$root/tools/pin-sources.sh"
grep -q '/usr/local/wheezy-php86' "$root/scripts/components/php.sh"
grep -q -- '--enable-pic' "$root/scripts/components/php.sh"
grep -q -- '--disable-opcache-jit' "$root/scripts/components/php.sh"
if grep -Eq -- '--with-pic|--disable-opcache([[:space:]]|$)' "$root/scripts/components/php.sh"; then
    echo 'Obsolete PHP configure options' >&2
    exit 1
fi
grep -q 'newpkg wr-php86 ' "$root/scripts/package.sh"
grep -q 'newpkg wr-apache-php86 ' "$root/scripts/package.sh"
grep -q 'PHP_MINOR_VERSION !== 6' "$root/scripts/test-packages.sh"
if grep -Eq 'php84|8\.4' "$root/scripts/components/php.sh" "$root/scripts/package.sh" "$root/scripts/test-packages.sh"; then
    echo 'Stale PHP 8.4 runtime paths' >&2
    exit 1
fi
echo 'PHP 8.6 build contract passed'
