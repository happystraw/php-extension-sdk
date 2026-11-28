#!/usr/bin/env bash
set -euo pipefail

version=$1
target=$2
thread_safety=$3
source_archive=$4
output=$5

[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
case "$target" in
    linux-x86_64-glibc|linux-aarch64-glibc|linux-x86_64-musl|linux-aarch64-musl|macos-x86_64|macos-aarch64) ;;
    *) exit 2 ;;
esac
case "$thread_safety" in
    nts) zts=--disable-zts ;;
    zts) zts=--enable-zts ;;
    *) exit 2 ;;
esac

source_archive=$(cd "$(dirname "$source_archive")" && pwd)/$(basename "$source_archive")
mkdir -p "$output"
output=$(cd "$output" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

mkdir "$work/source"
tar -xf "$source_archive" --strip-components=1 -C "$work/source"
cd "$work/source"
./configure --prefix=/usr/local --disable-all --disable-cgi --disable-phpdbg --disable-debug "$zts"
make install-headers INSTALL_ROOT="$work/staging"

package=php-$version-$target-$thread_safety
mkdir -p "$work/$package/licenses"
mv "$work/staging/usr/local/include/php" "$work/$package/include"
cp LICENSE "$work/$package/LICENSE"
while IFS= read -r -d '' notice; do
    mkdir -p "$work/$package/licenses/$(dirname "$notice")"
    cp "$notice" "$work/$package/licenses/$notice"
done < <(find . -type f \( -iname 'license*' -o -iname 'copying*' -o -name 'README.REDIST.BINS' \) -print0)

include="$work/$package/include"
cat > "$work/check.c" <<'CHECK'
#include "php.h"
#if USING_ZTS != EXPECT_ZTS || ZEND_DEBUG
#error Unexpected PHP build configuration
#endif
static const char *build_id = ZEND_MODULE_BUILD_ID;
CHECK
expect_zts=0
[[ "$thread_safety" != zts ]] || expect_zts=1
"${CC:-cc}" -DEXPECT_ZTS="$expect_zts" -I "$include" -I "$include/main" \
    -I "$include/Zend" -I "$include/TSRM" -I "$include/ext" -fsyntax-only "$work/check.c"

source_sha256=$(openssl dgst -sha256 "$source_archive" | awk '{print $NF}')
printf '%s\n' "php_version=$version" "target=$target" "thread_safety=$thread_safety" \
    "debug=false" "source_sha256=$source_sha256" "configure_flags=--disable-all --disable-cgi --disable-phpdbg --disable-debug $zts" \
    "build_environment=${PHP_BUILD_ENVIRONMENT:-}" \
    "macos_deployment_target=${MACOSX_DEPLOYMENT_TARGET:-}" > "$work/$package/build-info.txt"
tar -czf "$output/$package.tar.gz" -C "$work" "$package"
