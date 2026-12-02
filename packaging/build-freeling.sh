#!/usr/bin/env bash
# VERSION 1.0.0
#
# build-freeling.sh -- builds FreeLing Multilingual from this repository's
# own source, installs it into /opt/freeling-multilingual (every language
# and variant the repository holds), and copies everything installed into
# pkgroot/ for nfpm to package. FreeLing carries its own copies of the ICU
# and Boost libraries it was built against (bundle-libraries.sh), and every
# run path is relative to the file that holds it, so the whole folder can be
# moved and an upgrade of the system cannot break it.
#
# PREFIX=DIR installs into another folder than /opt/freeling-multilingual.
# LANGUAGES="en;es" builds only the languages named (all by default).
#
# Meant for a fresh, disposable machine or container (the GitHub build): it
# runs FreeLing's own "make install", which builds its dictionaries
# straight into the install folder. Run it as root, from the repository
# root:
#
#   packaging/build-freeling.sh
#
# It writes, in the repository root:
#   pkgroot/          everything the install put into the prefix (moved out
#                     of it), plus the documents
#   pkgdeps.txt       the distribution packages the installed programs and
#                     libraries need, one per line (found from their
#                     shared-library dependencies)

set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
repo="$(dirname "$here")"
jobs="${JOBS:-$(nproc)}"
prefix="${PREFIX:-/opt/freeling-multilingual}"
work="${WORK:-/tmp/freeling-build}"

rm -rf "$work" "$repo/pkgroot" "$repo/pkgdeps.txt"
mkdir -p "$work"

# What is in the prefix before the install: none of it is packaged.
mkdir -p "$prefix"
find "$prefix" -mindepth 1 \( -type f -o -type l \) | sort > "$work/before.txt"

# CMake 4 refuses the bundled dynet's cmake_minimum_required(2.8); GCC 15
# and later diagnose errors in templates that are never instantiated;
# libfoma is K&R C, which C23 (GCC 15's default) rejects.
langs=()
[ -n "${LANGUAGES:-}" ] && langs=(-DLANGUAGES="$LANGUAGES")
cmake -S "$repo" -B "$work/build" \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_INSTALL_PREFIX="$prefix" \
    -DCMAKE_POLICY_VERSION_MINIMUM=3.5 \
    -DCMAKE_CXX_FLAGS="-Wno-template-body" \
    -DCMAKE_C_FLAGS="-std=gnu17" \
    "${langs[@]}"
make -C "$work/build" -j"$jobs"
make -C "$work/build" install
rm -rf "$work/build"

# The library must hold the changes of FreeLing Multilingual.
lib="$prefix/lib/libfreeling.so"
for mark in LEX_PROB TAG_PROB; do
    [ "$(strings -e L "$lib" | grep -c -x "$mark" || true)" -ge 1 ] || { echo "$lib lacks the CoNLL column $mark" >&2; exit 1; }
done
[ "$(strings "$lib" | grep -c -x "NumbersLemma" || true)" -ge 1 ] || { echo "$lib lacks the option NumbersLemma" >&2; exit 1; }

# Own copies of ICU and Boost, and run paths relative to each file.
RELOCATABLE=yes "$here/bundle-libraries.sh" "$prefix"

# The distribution packages that provide the shared libraries the programs
# and libraries need, other than those installed here.
find "$prefix" -mindepth 1 \( -type f -o -type l \) | sort > "$work/after.txt"
comm -13 "$work/before.txt" "$work/after.txt" > "$work/new.txt"
own="$(grep -E '/lib/(freeling-multilingual/)?[^/]*\.so' "$work/new.txt" | xargs -r -n1 basename | sort -u)"
needed="$(grep -v '/share/' "$work/new.txt" | while read -r f; do
        [ -f "$f" ] && [ ! -L "$f" ] && file -b "$f" | grep -q '^ELF' && readelf -d "$f"
    done | sed -n 's/.*(NEEDED).*\[\(.*\)\]/\1/p' | sort -u)"
: > "$repo/pkgdeps.txt"
for lib in $needed; do
    grep -qx "$lib" <<<"$own" && continue
    path="$(ldconfig -p | awk -v l="$lib" '$1 == l {print $NF; exit}')"
    [ -n "$path" ] || { echo "no system library for $lib" >&2; exit 1; }
    path="$(realpath "$path")"
    if command -v pacman >/dev/null 2>&1; then
        pacman -Qoq "$path"
    elif command -v rpm >/dev/null 2>&1 && rpm -qf "$path" >/dev/null 2>&1; then
        rpm -qf --qf '%{NAME}\n' "$path"
    else
        dpkg -S "$path" 2>/dev/null | head -1 | cut -d: -f1
    fi
done | sort -u >> "$repo/pkgdeps.txt"
echo "dependencies:"
sed 's/^/  /' "$repo/pkgdeps.txt"
[ -s "$repo/pkgdeps.txt" ] || { echo "no dependencies found" >&2; exit 1; }

# Everything the install added, moved into pkgroot/, with the documents.
mkdir -p "$repo/pkgroot"
tar -cf - -T "$work/new.txt" --remove-files | tar -xf - -C "$repo/pkgroot"
docs="$repo/pkgroot$prefix/share/doc/freeling-multilingual"
mkdir -p "$docs"
cp "$repo/README.md" "$repo/CHANGES-MULTILINGUAL.md" "$repo/COPYING" "$docs/"
echo "packaged: $(wc -l < "$work/new.txt") files, $(du -sh "$repo/pkgroot" | cut -f1)"
