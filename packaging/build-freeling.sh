#!/usr/bin/env bash
# VERSION 1.3.0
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
#   pkgdata/LANG/     the data of each language (share/freeling/LANG), moved
#                     out of pkgroot/: each language is a package of its own,
#                     because all of them together exceed what GitHub lets a
#                     release file hold (2 GiB)
#   pkgdata/languages.txt  the languages, one per line
#   pkgdeps.txt       the distribution packages the installed programs and
#                     libraries need, one per line (found from their
#                     shared-library dependencies)

set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
repo="$(dirname "$here")"
jobs="${JOBS:-$(nproc)}"
prefix="${PREFIX:-/opt/freeling-multilingual}"
work="${WORK:-/tmp/freeling-build}"

rm -rf "$work" "$repo/pkgroot" "$repo/pkgdata" "$repo/pkgdeps.txt"
mkdir -p "$work"

# What is in the prefix before the install: none of it is packaged.
mkdir -p "$prefix"
find "$prefix" -mindepth 1 \( -type f -o -type l \) | sort > "$work/before.txt"

# PORTABLE=ON: no -march=native, so the package runs on any processor of its
# architecture, not only on one like the machine that built it.
# CMake 4 refuses the bundled dynet's cmake_minimum_required(2.8); GCC 15
# and later diagnose errors in templates that are never instantiated;
# libfoma is K&R C, which C23 (GCC 15's default) rejects.
langs=()
[ -n "${LANGUAGES:-}" ] && langs=(-DLANGUAGES="$LANGUAGES")
cmake -S "$repo" -B "$work/build" \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_INSTALL_PREFIX="$prefix" \
    -DCMAKE_POLICY_VERSION_MINIMUM=3.5 \
    -DPORTABLE=ON \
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
# The package that holds a library, tried under every name the library has:
# the path ldconfig gives, its real path, and each with /usr added or taken
# away (on merged-/usr systems such as Debian 12, a package may record
# /lib/... while the file's real path is /usr/lib/...).
apk_owner() {   # Alpine Linux: the package that holds a file, and its version
    apk info -W "$1" 2>/dev/null | sed -n 's/.* is owned by //p' | head -1
}
system_library() {   # where the system keeps a library, by its soname
    local p
    p="$(ldconfig -p 2>/dev/null | awk -v l="$1" '$1 == l {print $NF; exit}')"
    if [ -z "$p" ]; then
        # The musl C library (Alpine Linux) has no ldconfig cache
        for d in /lib /usr/lib /usr/local/lib /lib64 /usr/lib64; do
            [ -e "$d/$1" ] && { p="$d/$1"; break; }
        done
    fi
    printf '%s' "$p"
}
owner_of() {
    local p cands=()
    for p in "$1" "$(realpath "$1")"; do
        cands+=("$p")
        case "$p" in
            /usr/*) cands+=("${p#/usr}") ;;
            *) cands+=("/usr$p") ;;
        esac
    done
    for p in "${cands[@]}"; do
        if command -v pacman >/dev/null 2>&1 && pacman -Qoq "$p" >/dev/null 2>&1; then
            pacman -Qoq "$p"; return 0
        elif command -v rpm >/dev/null 2>&1 && rpm -qf "$p" >/dev/null 2>&1; then
            rpm -qf --qf '%{NAME}\n' "$p" | head -1; return 0
        elif command -v dpkg >/dev/null 2>&1 && dpkg -S "$p" >/dev/null 2>&1; then
            dpkg -S "$p" | head -1 | cut -d: -f1; return 0
        elif command -v apk >/dev/null 2>&1 && [ -n "$(apk_owner "$p")" ]; then
            apk_owner "$p" | sed -E 's/-[0-9][^-]*-r[0-9]+$//'; return 0
        fi
    done
    return 1
}
: > "$repo/pkgdeps.txt"
for lib in $needed; do
    grep -qx "$lib" <<<"$own" && continue
    path="$(system_library "$lib")"
    [ -n "$path" ] || { echo "no system library for $lib" >&2; exit 1; }
    owner_of "$path" || { echo "no package holds $path" >&2; exit 1; }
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

# The data of each language into a package of its own: everything in
# share/freeling but common (shared by all languages) and config (small).
\rm -rf "$repo/pkgdata"
mkdir -p "$repo/pkgdata"
: > "$repo/pkgdata/languages.txt"
for d in "$repo/pkgroot$prefix"/share/freeling/*/; do
    l="$(basename "$d")"
    case "$l" in common|config) continue ;; esac
    mkdir -p "$repo/pkgdata/$l$prefix/share/freeling" "$repo/pkgdata/$l$prefix/share/doc/freeling-multilingual-data-$l"
    mv "$d" "$repo/pkgdata/$l$prefix/share/freeling/$l"
    cp "$repo/COPYING" "$repo/pkgdata/$l$prefix/share/doc/freeling-multilingual-data-$l/"
    echo "$l" >> "$repo/pkgdata/languages.txt"
    echo "language data: $l, $(du -sh "$repo/pkgdata/$l" | cut -f1)"
done
[ -s "$repo/pkgdata/languages.txt" ] || { echo "no language data found" >&2; exit 1; }
echo "programs, libraries and shared data: $(du -sh "$repo/pkgroot" | cut -f1)"
