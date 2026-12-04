#!/usr/bin/env bash
# VERSION 2.1.0
#
# attach-data-packages.sh -- attaches the language data packages in a folder
# to the release of their own, "language-data", each also under its stable
# name (the name without the release in it), only those it does not already
# hold; then takes away the data packages of earlier releases from it, and,
# if asked, the data packages left on a program release. Run by the GitHub
# workflows, with GH_TOKEN and GITHUB_REPOSITORY set.
#
# Usage: packaging/attach-data-packages.sh TAG DIR [FINGERPRINT] [REMOVE_FROM]
#
#   TAG          the release the packages were built for (261203): the
#                release in their names
#   DIR          the folder holding them under their own names
#   FINGERPRINT  the fingerprint of the source's data (written into the
#                data release's notes, so that a release whose data did not
#                change attaches nothing); optional
#   REMOVE_FROM  a program release (261203) whose own data packages are to
#                be taken away once every one of them is on the data
#                release; optional
#
# The stable names are hard links in DIR, so they take no disk space. Each
# file is uploaded on its own, with up to three tries, and one line is
# printed per file. A file the data release already holds, fully uploaded,
# is skipped, so a second run after an interruption uploads only what is
# missing; an asset left half-uploaded is replaced. Nothing is taken away
# unless every file of DIR was attached.

set -euo pipefail

tag="${1:?usage: attach-data-packages.sh TAG DIR [FINGERPRINT] [REMOVE_FROM]}"
dir="${2:?usage: attach-data-packages.sh TAG DIR [FINGERPRINT] [REMOVE_FROM]}"
fingerprint="${3:-}"
remove_from="${4:-}"
repo="${GITHUB_REPOSITORY:?GITHUB_REPOSITORY is not set}"
data_release="language-data"
cd "$dir"

stable_name() {     # the stable name of a data package, or nothing
    local f="$1" l
    case "$f" in
        freeling-multilingual-data-*.noarch.rpm)      l="${f#freeling-multilingual-data-}"; l="${l%%-4.2.99*}"; echo "freeling-multilingual-data-$l.noarch.rpm" ;;
        freeling-multilingual-data-*_all.deb)         l="${f#freeling-multilingual-data-}"; l="${l%%_*}";       echo "freeling-multilingual-data-${l}_all.deb" ;;
        freeling-multilingual-data-*-any.pkg.tar.zst) l="${f#freeling-multilingual-data-}"; l="${l%%-4.2.99*}"; echo "freeling-multilingual-data-$l-any.pkg.tar.zst" ;;
        freeling-multilingual-data-*-[0-9]*.tar.gz)   l="${f#freeling-multilingual-data-}"; l="${l%-*.tar.gz}"; echo "freeling-multilingual-data-$l.tar.gz" ;;
        freeling-multilingual-data-*-[0-9]*.zip)      l="${f#freeling-multilingual-data-}"; l="${l%-*.zip}";    echo "freeling-multilingual-data-$l.zip" ;;
        freeling-multilingual-data-*_noarch.apk)      l="${f#freeling-multilingual-data-}"; l="${l%%_*}";       echo "freeling-multilingual-data-${l}_noarch.apk" ;;
    esac
}

versioned() {       # true when the name carries a release (it is not a stable name)
    case "$1" in
        *-4.2.99-*|*_4.2.99-*|freeling-multilingual-data-*-[0-9]*.tar.gz|freeling-multilingual-data-*-[0-9]*.zip) return 0 ;;
    esac
    return 1
}

for f in freeling-multilingual-data-*; do        # the folder holds this build's packages only (apk's release is a number, not the tag)
    [ -f "$f" ] || continue
    s="$(stable_name "$f")"
    [ -n "$s" ] && [ "$s" != "$f" ] && [ ! -e "$s" ] && ln "$f" "$s"
done

notes="Language data of FreeLing Multilingual: one package per language, in six formats, the same for every system and architecture. See the README for which to download.

Built for release $tag.${fingerprint:+
Data fingerprint: $fingerprint}"
if ! rid="$(gh api "repos/$repo/releases/tags/$data_release" --jq .id 2>/dev/null)"; then
    echo "making the release $data_release"
    rid="$(gh api -X POST "repos/$repo/releases" -f tag_name="$data_release" -f name="FreeLing Multilingual: language data" \
           -f body="$notes" -f make_latest=false --jq .id)"
fi

assets() {          # name<TAB>id<TAB>state of every asset of release id $1
    gh api --paginate "repos/$repo/releases/$1/assets?per_page=100" --jq '.[] | "\(.name)\t\(.id)\t\(.state)"'
}
have="$(assets "$rid" | awk -F'\t' '$3 == "uploaded" {print $1}')"

total=0; sent=0; skipped=0; failed=0
for f in freeling-multilingual-data-*; do
    [ -f "$f" ] || continue
    total=$((total + 1))
    if grep -qxF "$f" <<<"$have"; then
        skipped=$((skipped + 1)); echo "already attached  $f"; continue
    fi
    ok=no
    for try in 1 2 3; do
        if gh release upload "$data_release" "$f" --clobber -R "$repo"; then ok=yes; break; fi
        echo "try $try failed     $f"; sleep 20
    done
    if [ "$ok" = yes ]; then sent=$((sent + 1)); echo "attached          $f"
    else failed=$((failed + 1)); echo "NOT ATTACHED      $f"; fi
done
echo "$total file(s): $sent attached, $skipped already attached, $failed not attached"
[ "$failed" -eq 0 ] || exit 1

# the data packages of earlier releases, superseded by these
mine="$(ls freeling-multilingual-data-* 2>/dev/null || true)"
while IFS=$'\t' read -r name id state; do
    [ -n "$name" ] || continue
    case "$name" in freeling-multilingual-data-*) ;; *) continue ;; esac
    if versioned "$name" && ! grep -qxF "$name" <<<"$mine"; then
        gh api -X DELETE "repos/$repo/releases/assets/$id" && echo "superseded, taken away  $name"
    fi
done <<<"$(assets "$rid")"

gh api -X PATCH "repos/$repo/releases/$rid" -f body="$notes" -f make_latest=false >/dev/null
echo "notes of $data_release written (built for $tag${fingerprint:+, fingerprint $fingerprint})"

# the data packages left on a program release, once every one is here
if [ -n "$remove_from" ]; then
    now="$(assets "$rid" | awk -F'\t' '$3 == "uploaded" {print $1}')"
    pid="$(gh api "repos/$repo/releases/tags/$remove_from" --jq .id)"
    missing=0
    while IFS=$'\t' read -r name id state; do
        case "$name" in freeling-multilingual-data-*) ;; *) continue ;; esac
        if versioned "$name" && ! grep -qxF "$name" <<<"$now"; then
            echo "NOT ON $data_release, so nothing is taken from $remove_from: $name"; missing=$((missing + 1))
        fi
    done <<<"$(assets "$pid")"
    [ "$missing" -eq 0 ] || exit 1
    while IFS=$'\t' read -r name id state; do
        case "$name" in freeling-multilingual-data-*) ;; *) continue ;; esac
        gh api -X DELETE "repos/$repo/releases/assets/$id" && echo "taken from $remove_from (it is on $data_release)  $name"
    done <<<"$(assets "$pid")"
fi
