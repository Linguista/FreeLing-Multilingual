#!/usr/bin/env bash
# VERSION 1.0.0
#
# make-apk.sh -- makes the Alpine Linux packages of FreeLing Multilingual
# with Alpine's own abuild, from what build-freeling.sh left in the
# repository (pkgroot/, pkgdata/, pkgdeps.txt): the program package, and
# with LANGUAGES=yes one package per language's data. Run as root in an
# Alpine container; abuild itself runs as an ordinary user, "builder",
# made here. The packages are signed with a key made for this build, whose
# public half (builder-XXXXXXXX.rsa.pub, a name apk looks for in
# /etc/apk/keys) is left beside them and put in /etc/apk/keys.
#
#   make-apk.sh RELEASE ARCH OUTDIR
#   APK_WORK=/mnt LANGUAGES=yes make-apk.sh RELEASE ARCH OUTDIR
#
# RELEASE is apk's package release, a number; ARCH is x86_64 or aarch64.
# The program package is named freeling-multilingual-alpine-VERSION-rRELEASE-ARCH.apk,
# since Alpine's own names carry no architecture and both are attached to
# the same release; the data packages keep abuild's names
# (freeling-multilingual-data-es-VERSION-rRELEASE.apk).
set -euo pipefail
rel="$1"; arch="$2"; out="$3"
repo="$(cd "$(dirname "$0")/.." && pwd)"
ver=4.2.99
mkdir -p "$out"
apk add -q abuild
id builder >/dev/null 2>&1 || { adduser -D builder; addgroup builder abuild; }
su builder -c "abuild-keygen -a -n -q" >/dev/null 2>&1 || su builder -c "abuild-keygen -a -n"
key="$(ls /home/builder/.abuild/*.rsa | head -1)"
cp "$key.pub" /etc/apk/keys/
cp "$key.pub" "$out/"           # under its own name: apk finds a key by the name the signature gives
# APK_WORK: where abuild works (it holds a copy of everything packaged)
work="${APK_WORK:-/tmp}/apkbuild"; dest="${APK_WORK:-/tmp}/apkrepo"
rm -rf "$work" "$dest"; mkdir -p "$work" "$dest"; chown builder "$work" "$dest"

apkbuild() {   # name arch depends description source-folder
    local d="$work/$1"
    mkdir -p "$d"
    cat > "$d/APKBUILD" <<APK
pkgname=$1
pkgver=$ver
pkgrel=$rel
pkgdesc="$4"
url="https://github.com/Linguista/FreeLing-Multilingual"
arch="$2"
license="AGPL-3.0-or-later"
depends="$3"
options="!check !strip !tracedeps !fhs"
source=""
package() {
	mkdir -p "\$pkgdir"
	cp -a "$5/." "\$pkgdir/"
}
APK
    chown -R builder "$d"
    su builder -c "cd '$d' && REPODEST='$dest' abuild -d rootpkg"
}

apkbuild freeling-multilingual "$arch" "$(tr '\n' ' ' < "$repo/pkgdeps.txt")" \
    "FreeLing language analysis, with its own ICU and Boost, in /opt/freeling-multilingual" "$repo/pkgroot"
if [ "${LANGUAGES:-}" = yes ]; then
    while read -r l; do
        apkbuild "freeling-multilingual-data-$l" noarch freeling-multilingual \
            "FreeLing Multilingual's data for the language $l" "$repo/pkgdata/$l"
    done < "$repo/pkgdata/languages.txt"
fi
find "$dest" -name '*.apk' | while read -r f; do
    b="$(basename "$f")"
    case "$b" in
        freeling-multilingual-$ver-*) cp "$f" "$out/freeling-multilingual-alpine-$ver-r$rel-$arch.apk" ;;
        *) cp "$f" "$out/$b" ;;
    esac
done
ls -l "$out"
