#!/usr/bin/env bash
# VERSION 1.0.0
#
# attach-data-packages.sh -- attaches the language data packages in a folder
# to a GitHub release, each also under its stable name (the name without the
# release in it), and only those the release does not already have. Run by
# the GitHub workflows, with GH_TOKEN and GITHUB_REPOSITORY set.
#
# Usage: packaging/attach-data-packages.sh TAG DIR
#
# The stable names are hard links in DIR, so they take no disk space. Each
# file is uploaded on its own, with up to three tries, and one line is
# printed per file; a file the release already holds, fully uploaded, is
# skipped, so a second run after an interruption uploads only what is
# missing. An asset left half-uploaded by an interruption is replaced.

set -euo pipefail

tag="${1:?usage: attach-data-packages.sh TAG DIR}"
dir="${2:?usage: attach-data-packages.sh TAG DIR}"
repo="${GITHUB_REPOSITORY:?GITHUB_REPOSITORY is not set}"
cd "$dir"

for f in freeling-multilingual-data-*; do
    [ -f "$f" ] || continue
    case "$f" in
        *.noarch.rpm)      l="${f#freeling-multilingual-data-}"; l="${l%%-4.2.99*}"; s="freeling-multilingual-data-$l.noarch.rpm" ;;
        *_all.deb)         l="${f#freeling-multilingual-data-}"; l="${l%%_*}";       s="freeling-multilingual-data-${l}_all.deb" ;;
        *-any.pkg.tar.zst) l="${f#freeling-multilingual-data-}"; l="${l%%-4.2.99*}"; s="freeling-multilingual-data-$l-any.pkg.tar.zst" ;;
        *-"$tag".tar.gz)   l="${f#freeling-multilingual-data-}"; l="${l%-$tag.tar.gz}"; s="freeling-multilingual-data-$l.tar.gz" ;;
        *-"$tag".zip)      l="${f#freeling-multilingual-data-}"; l="${l%-$tag.zip}";    s="freeling-multilingual-data-$l.zip" ;;
        *) continue ;;
    esac
    [ "$s" = "$f" ] || [ -e "$s" ] || ln "$f" "$s"
done

rid="$(gh api "repos/$repo/releases/tags/$tag" --jq .id)"
have="$(gh api --paginate "repos/$repo/releases/$rid/assets?per_page=100" --jq '.[] | select(.state == "uploaded") | .name')"

total=0; sent=0; skipped=0; failed=0
for f in freeling-multilingual-data-*; do
    [ -f "$f" ] || continue
    total=$((total + 1))
    if grep -qxF "$f" <<<"$have"; then
        skipped=$((skipped + 1)); echo "already attached  $f"; continue
    fi
    ok=no
    for try in 1 2 3; do
        if gh release upload "$tag" "$f" --clobber -R "$repo"; then ok=yes; break; fi
        echo "try $try failed     $f"; sleep 20
    done
    if [ "$ok" = yes ]; then
        sent=$((sent + 1)); echo "attached          $f"
    else
        failed=$((failed + 1)); echo "NOT ATTACHED      $f"
    fi
done

echo "$total file(s): $sent attached, $skipped already attached, $failed not attached"
[ "$failed" -eq 0 ]
