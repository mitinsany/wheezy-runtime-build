#!/bin/sh
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
mkdir "$tmp/Zend"
cp "$root/upstream/php/Zend/zend_portability.h" "$tmp/Zend/"
if [ -f "$root/patches/php-gcc-generic.patch" ]; then
    (cd "$tmp" && patch -p1 < "$root/patches/php-gcc-generic.patch")
fi
awk '
    /^#if __cplusplus$/ { block=$0 ORS; capture=1; next }
    capture {
        block=block $0 ORS
        if ($0 == "#endif") {
            if (block ~ /ZEND_CONTAINER_OF/) { printf "%s", block; exit }
            capture=0
        }
    }
' "$tmp/Zend/zend_portability.h" > "$tmp/container.h"
test -s "$tmp/container.h"
cat > "$tmp/probe.c" <<'C'
#include <stddef.h>
#ifndef ZEND_GCC_VERSION
#define ZEND_GCC_VERSION 4007
#endif
#define ZEND_TYPEOF(x) __typeof__(x)
#include "container.h"
struct object { int prefix; int member; };
int main(void)
{
    struct object obj = {1, 2};
    return ZEND_CONTAINER_OF(&obj.member, struct object, member) != &obj;
}
C
cc -std=c99 -pedantic-errors "$tmp/probe.c" -o "$tmp/old-compiler"
"$tmp/old-compiler"
cc -std=c11 -pedantic-errors -DZEND_GCC_VERSION=12000 "$tmp/probe.c" -o "$tmp/new-compiler"
"$tmp/new-compiler"
echo 'PHP container-of portability checks passed'
