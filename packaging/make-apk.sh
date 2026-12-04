#!/usr/bin/env bash
# VERSION 1.1.1
#
# make-apk.sh -- makes the Alpine Linux packages of FreeLing Multilingual
# with Alpine's own abuild, from what build-freeling.sh left in the
# repository (pkgroot/, pkgdata/, pkgdeps.txt): the program package, and
# with LANGUAGES=yes one package per language's data. Run as root in an
# Alpine container; abuild itself runs as an ordinary user, "builder",
# made here.
#
# THE SIGNING KEY. With APK_PRIVATE_KEY set (the private key in PEM form,
# which the workflow takes from the repository secret of that name), the
# packages are signed with that permanent key, under the name
# linguista-freeling-multilingual.rsa (APK_KEY_NAME to change it): the
# public key a user puts once in /etc/apk/keys/ is then good for every
# release. When packaging/linguista-freeling-multilingual.rsa.pub is in the
# repository, the key of the secret must be its private half, or nothing is
# made. Without APK_PRIVATE_KEY (a fork, a local build) a key is made for
# this build alone (builder-XXXXXXXX.rsa), and said so. Either way the
# public half is left beside the packages, under the name apk looks for,
# and put in /etc/apk/keys.
#
#   make-apk.sh RELEASE ARCH OUTDIR
#   APK_WORK=/mnt LANGUAGES=yes make-apk.sh RELEASE ARCH OUTDIR
#   APK_PRIVATE_KEY="$(cat key.rsa)" make-apk.sh RELEASE ARCH OUTDIR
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
apk add -q abuild openssl
id builder >/dev/null 2>&1 || { adduser -D builder; addgroup builder abuild; }
keyname="${APK_KEY_NAME:-linguista-freeling-multilingual.rsa}"
if [ -n "${APK_PRIVATE_KEY:-}" ]; then
    mkdir -p /home/builder/.abuild
    key="/home/builder/.abuild/$keyname"
    ( umask 077; printf '%s\n' "$APK_PRIVATE_KEY" | tr -d '\r' > "$key" )
    if grep -q "BEGIN PUBLIC KEY" "$key"; then
        echo "APK_PRIVATE_KEY holds a PUBLIC key. The secret must hold the private key: the whole of linguista-freeling-multilingual.rsa, from -----BEGIN PRIVATE KEY----- to -----END PRIVATE KEY-----"
        exit 1
    fi
    if ! grep -q "BEGIN .*PRIVATE KEY" "$key"; then
        echo "APK_PRIVATE_KEY has no -----BEGIN PRIVATE KEY----- line: paste the whole of linguista-freeling-multilingual.rsa into the secret, its first and last lines included"
        exit 1
    fi
    openssl pkey -in "$key" -pubout -out "$key.pub" 2>/dev/null || { echo "APK_PRIVATE_KEY is not a private key OpenSSL can read (it has $(wc -l < "$key") lines)"; exit 1; }
    published="$repo/packaging/$keyname.pub"
    if [ -f "$published" ]; then
        if ! cmp -s <(openssl pkey -pubin -in "$published" -outform DER) <(openssl pkey -pubin -in "$key.pub" -outform DER); then
            echo "The key of APK_PRIVATE_KEY is not the private half of $published: nothing is made"
            exit 1
        fi
        echo "signing key: $keyname (the permanent key, matching packaging/$keyname.pub)"
    else
        echo "signing key: $keyname (the permanent key; packaging/$keyname.pub is not in the repository to check it against)"
    fi
    echo "PACKAGER_PRIVKEY=\"$key\"" > /home/builder/.abuild/abuild.conf
    chown -R builder /home/builder/.abuild
else
    su builder -c "abuild-keygen -a -n -q" >/dev/null 2>&1 || su builder -c "abuild-keygen -a -n"
    key="$(ls /home/builder/.abuild/*.rsa | head -1)"
    echo "signing key: $(basename "$key"), made for this build alone (no APK_PRIVATE_KEY)"
fi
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
