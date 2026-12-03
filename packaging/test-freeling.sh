#!/usr/bin/env bash
# VERSION 1.1.0
#
# test-freeling.sh -- checks an installed FreeLing Multilingual:
#   - the library holds its changes (the CoNLL columns LEX_PROB and
#     TAG_PROB, the option NumbersLemma, the ambiguous-multiwords change);
#   - every language config analyzes a sentence of its language, at the
#     output level the config sets, and exits cleanly;
#   - FreeLing for Chilean Spanish's variant (es-cl) is not installed;
#   - Spanish dates and numbers: by default "el diez de diciembre" is one
#     date token, as FreeLing has always read it; with --nodate and
#     --numlemma form it is diez (a number, lemma diez), de, diciembre
#     (a noun, lemma diciembre), and a number written in words keeps its
#     word as lemma;
#   - the CoNLL columns LEX_PROB and TAG_PROB hold a probability for every
#     token;
#   - a multiword marked ambiguous (A) is decided by the tagger: a ver is a +
#     ver in "voy a ver la película" and one token in "a ver, dime qué
#     pasó";
#   - a known root is not taken apart: acompañarlo is acompañar + lo, not
#     the prefix a + compañar + lo; the optional section <HiatusRoots> of
#     the affix file takes yes or no, and nothing else;
#   - the name classes: with <FixedClasses> added to the name recognizer's
#     file (np.dat), Pedro takes the class given there;
#   - FreeLing Old (es-old) parses (its config names the parser's files
#     where FreeLing has them);
#   - on Linux and macOS every ICU and Boost library comes from FreeLing's
#     own copies in PREFIX/lib/freeling-multilingual (bundle-libraries.sh).
# Every tagged analysis asks for FreeLing's own output format (--output
# freeling).
#
# Usage, from the repository root: packaging/test-freeling.sh
# PREFIX=DIR names the install folder (default /opt/freeling-multilingual).
# LANGUAGES="en;es" checks only the languages named (all installed by
# default). On macOS, GNU coreutils and binutils (sha256sum, strings -e L)
# must come first in PATH. On Windows (MSYS2's UCRT64 shell) it runs
# analyzer.exe itself, with FREELINGSHARE set as analyze.bat sets it; the
# library is libfreeling.dll, whose wide strings are 16-bit.

set -euo pipefail
prefix="${PREFIX:-/opt/freeling-multilingual}"
lib="$prefix/lib/libfreeling.so"
[ -e "$lib" ] || lib="$prefix/lib/libfreeling.dylib"
[ -e "$lib" ] || lib="$prefix/lib/libfreeling.dll"
[ -e "$lib" ] || lib="$prefix/bin/libfreeling.dll"
share="$prefix/share/freeling"
wide=L
if [ -e "$prefix/bin/analyzer.exe" ]; then
    windows=yes
    wide=l
    export FREELINGSHARE="$(cygpath -m "$share")"
    export PATH="$prefix/bin:$prefix/lib:$PATH"
    analyze() { "$prefix/bin/analyzer.exe" -f "$(cygpath -m "$share/config/$1")" "${@:2}"; }
    path_arg() { cygpath -m "$1"; }
else
    windows=no
    analyze() { "$prefix/bin/analyze" -f "$@"; }
    path_arg() { printf '%s' "$1"; }
fi
fail() { echo "FAIL  $*"; exit 1; }

n=$(strings -e "$wide" "$lib" | grep -c -x -E "LEX_PROB|TAG_PROB" || true)
[ "$n" -eq 2 ] || fail "$lib: no LEX_PROB and TAG_PROB columns"
[ "$(strings "$lib" | grep -c -x "NumbersLemma" || true)" -ge 1 ] || fail "$lib: no option NumbersLemma"
n=$(strings -e "$wide" "$lib" | grep -c "Invalid weight in ambiguous locution entry" || true)
[ "$n" -ge 1 ] || fail "$lib: multiwords marked ambiguous are not decided by the tagger"
echo "ok    $(basename "$lib") has the probability columns, NumbersLemma and the ambiguous-multiwords change"

[ ! -e "$share/es/es-cl" ] && [ ! -e "$share/config/es-cl.cfg" ] \
    || fail "the es-cl variant is installed (it belongs to FreeLing for Chilean Spanish)"
echo "ok    no es-cl variant"

if [ "$windows" = no ]; then
    bdir="$prefix/lib/freeling-multilingual"
    [ -d "$bdir" ] && [ -n "$(ls -A "$bdir")" ] || fail "$bdir: FreeLing's own ICU and Boost are not there"
    if [ "$(uname -s)" = Darwin ]; then
        bad="$(for f in "$prefix"/bin/* "$prefix"/lib/*.dylib "$bdir"/*; do
                   otool -h "$f" >/dev/null 2>&1 && otool -L "$f" | tail -n +2 | awk '{print $1}'
               done | grep -E '/lib(icu|boost_)' | grep -v "^$bdir/" | sort -u || true)"
    else
        bdir="$(realpath "$bdir")"
        bad="$(for f in "$prefix"/bin/* "$prefix"/lib/*.so "$bdir"/*; do
                   readelf -h "$f" >/dev/null 2>&1 && LD_LIBRARY_PATH= ldd "$f"
               done | awk '$1 ~ /^lib(icu|boost_)/ {print $1, $3}' | while read -r l p; do
                   case "$(realpath -m "$p")" in "$bdir"/*) ;; *) echo "$l => $p" ;; esac
               done | sort -u || true)"
    fi
    [ -z "$bad" ] || { echo "$bad"; fail "ICU or Boost not loaded from $bdir"; }
    echo "ok    every ICU and Boost library comes from FreeLing's own copies ($(ls "$bdir" | wc -l | tr -d ' ') in $bdir)"
fi

# One sentence per config, in its language.
sentence() {
    case "$1" in
        as) echo "Los gatos duermen en casa." ;;
        ca|ca-balear|ca-valencia) echo "Els gats dormen a casa." ;;
        cs) echo "Kočky spí doma." ;;
        cy) echo "Mae'r cathod yn cysgu gartref." ;;
        de) echo "Die Katzen schlafen zu Hause." ;;
        en) echo "The cats are sleeping at home." ;;
        es|es-ar) echo "Los gatos duermen en la casa." ;;
        es-old) echo "Et dixo el rey." ;;
        fr) echo "Les chats dorment à la maison." ;;
        gl) echo "Os gatos dormen na casa." ;;
        hr) echo "Mačke spavaju kod kuće." ;;
        it) echo "I gatti dormono a casa." ;;
        nb) echo "Kattene sover hjemme." ;;
        pt) echo "Os gatos dormem em casa." ;;
        ru) echo "Кошки спят дома." ;;
        sl) echo "Mačke spijo doma." ;;
        *) echo "" ;;
    esac
}
checked=0
for cfg in "$share"/config/*.cfg; do
    c="$(basename "$cfg" .cfg)"
    [ "$c" = ident ] && continue
    base="${c%%-*}"
    if [ -n "${LANGUAGES:-}" ]; then
        case ";$LANGUAGES;" in *";$base;"*) ;; *) continue ;; esac
    fi
    s="$(sentence "$c")"
    [ -n "$s" ] || fail "no test sentence for the config $c"
    status=0
    # each config at its own output level (Czech's is morfo: FreeLing has
    # no Czech tagger)
    out="$(echo "$s" | analyze "$c.cfg" --output freeling --nonec --sense none 2>&1)" || status=$?
    [ "$status" -eq 0 ] || { echo "$out"; fail "analyze with $c.cfg exited with $status"; }
    # one line per token; at the morfo level a word the dictionary does not
    # know is a line holding only its form
    lines=$(echo "$out" | awk 'NF >= 1 {n++} END {print n + 0}')
    [ "$lines" -ge 3 ] || { echo "$out"; fail "analyze with $c.cfg gave $lines token lines"; }
    echo "ok    $c.cfg: $lines tokens"
    checked=$((checked + 1))
done
[ "$checked" -gt 0 ] || fail "no config checked"
echo "ok    $checked configs analyze a sentence of their language"

if [ -f "$share/config/es.cfg" ]; then
    out="$(echo "Fue el diez de diciembre." | analyze es.cfg --outlv tagged --output freeling --nonec --sense none 2>&1)" || { echo "$out"; fail "analyze with es.cfg"; }
    echo "$out"
    echo "$out" | grep -q " W " || fail "by default el diez de diciembre is not a date token (W), as FreeLing reads it"
    echo "ok    by default el diez de diciembre is one date token, as FreeLing has always read it"

    out="$(echo "Fue el diez de diciembre y llegaron veintitrés personas." | analyze es.cfg --nodate --numlemma form --outlv tagged --output freeling --nonec --sense none 2>&1)" || { echo "$out"; fail "analyze with es.cfg --nodate --numlemma form"; }
    echo "$out"
    echo "$out" | grep -q "^diez diez Z" && echo "$out" | grep -q "^de de SP" \
        && echo "$out" | grep -q "^diciembre diciembre NCMS" && echo "$out" | grep -q "^veintitrés veintitrés Z" \
        || fail "with --nodate --numlemma form: not diez (Z, lemma diez), de, diciembre (NCMS, lemma diciembre), veintitrés (Z, lemma veintitrés)"
    out="$(echo "Llegaron veintitrés personas." | analyze es.cfg --outlv tagged --output freeling --nonec --sense none 2>&1)" || { echo "$out"; fail "analyze with es.cfg"; }
    echo "$out" | grep -q "^veintitrés 23 Z" || { echo "$out"; fail "by default veintitrés is not lemma 23, as FreeLing reads it"; }
    status=0
    out="$(echo "Diez." | analyze es.cfg --numlemma words --outlv tagged --output freeling 2>&1)" || status=$?
    [ "$status" -ne 0 ] || { echo "$out"; fail "--numlemma words was accepted (only value and form are)"; }
    echo "ok    with --nodate --numlemma form: diez de diciembre is diez, de, diciembre, and numbers keep their words as lemma"

    cols="$(mktemp)"
    printf '<Columns>\nID FORM LEMMA TAG LEX_PROB TAG_PROB\n</Columns>\n' > "$cols"
    status=0
    out="$(echo "Bueno, yo creo que es bueno." | analyze es.cfg --outlv tagged --output conll --oconll "$(path_arg "$cols")" --nonec --sense none 2>&1)" || status=$?
    \rm -f "$cols"
    echo "$out"
    [ "$status" -eq 0 ] || fail "analyze with es.cfg and the probability columns"
    lines=$(echo "$out" | awk 'NF > 0 {n++} END {print n + 0}')
    bad=$(echo "$out" | awk 'NF > 0 && (NF != 6 || $5 !~ /^[01](\.[0-9]+)?(e-[0-9]+)?$/ || $6 !~ /^[01](\.[0-9]+)?(e-[0-9]+)?$/ || $5 > 1 || $6 > 1) {n++} END {print n + 0}')
    [ "$lines" -ge 8 ] && [ "$bad" -eq 0 ] \
        || fail "LEX_PROB and TAG_PROB: $bad of $lines token lines without two probabilities from 0 to 1"
    echo "ok    the CoNLL columns LEX_PROB and TAG_PROB hold a probability for every token"

    # the copy names its tag set relative to itself (./tagset.dat), so the
    # tag set is copied beside it (a full path would not do on Windows,
    # where FreeLing does not read D:/... as absolute)
    locdir="$(mktemp -d)"
    loc="$locdir/locucions.dat"
    cp "$share/es/tagset.dat" "$locdir/"
    cp "$share/es/locucions.dat" "$loc"
    # a_ver, marked ambiguous, added inside the Multiwords section
    awk '{ if ($0 == "</Multiwords>") print "a_ver a_ver I A"; print }' "$loc" > "$loc.2" && mv "$loc.2" "$loc"
    grep -q "^a_ver a_ver I A$" "$loc" || fail "the test multiword file has no a_ver marked A"
    out="$(echo "Voy a ver la película." | analyze es.cfg --floc "$(path_arg "$loc")" --outlv tagged --output freeling --nonec --sense none 2>&1)" || { echo "$out"; fail "analyze with es.cfg and the test multiwords"; }
    echo "$out"
    echo "$out" | grep -q "^a a SP" && echo "$out" | grep -q "^ver ver VMN0000" \
        || fail "a ver was not read as a + ver in voy a ver la película (a_ver is marked A)"
    out="$(echo "A ver, dime qué pasó." | analyze es.cfg --floc "$(path_arg "$loc")" --outlv tagged --output freeling --nonec --sense none 2>&1)" || { echo "$out"; fail "analyze with es.cfg and the test multiwords"; }
    echo "$out"
    \rm -f "$loc" "$locdir/tagset.dat"
    rmdir "$locdir"
    echo "$out" | grep -q "^A_ver a_ver I" || fail "a ver before a comma was not kept as the multiword a_ver"
    echo "ok    the tagger decides the ambiguous multiword a ver: a + ver in voy a ver, a_ver in a ver, dime"

    out="$(echo "Quiero acompañarlo." | analyze es.cfg --outlv tagged --output freeling --nonec --sense none 2>&1)" || { echo "$out"; fail "analyze with es.cfg"; }
    echo "$out"
    echo "$out" | grep -q "^acompañar acompañar VMN0000" && echo "$out" | grep -q "^lo lo PP3MSA0" \
        || fail "acompañarlo was not read as acompañar + lo (a known root must not be taken apart)"
    afx="$(mktemp)"
    { printf '<HiatusRoots>\nyes\n</HiatusRoots>\n'; cat "$share/es/afixos.dat"; } > "$afx"
    out="$(echo "Quiero reírme." | analyze es.cfg --fafx "$(path_arg "$afx")" --outlv tagged --output freeling --nonec --sense none 2>&1)" || { echo "$out"; fail "analyze with <HiatusRoots> yes"; }
    echo "$out"
    echo "$out" | grep -q "^reír reír VMN0000" || fail "with <HiatusRoots> yes, reírme was not reír + me"
    { printf '<HiatusRoots>\nmaybe\n</HiatusRoots>\n'; cat "$share/es/afixos.dat"; } > "$afx"
    status=0
    out="$(echo "Diez." | analyze es.cfg --fafx "$(path_arg "$afx")" --outlv tagged --output freeling 2>&1)" || status=$?
    \rm -f "$afx"
    [ "$status" -ne 0 ] || { echo "$out"; fail "<HiatusRoots> maybe was accepted (only yes and no are)"; }
    echo "ok    a known root is not taken apart (acompañar + lo), and <HiatusRoots> takes only yes or no"

    npf="$(mktemp)"
    { cat "$share/es/np.dat"; printf '<FixedClasses>\npedro NP00V00\n</FixedClasses>\n'; } > "$npf"
    out="$(echo "Vivo con Pedro." | analyze es.cfg --fnp "$(path_arg "$npf")" --outlv tagged --output freeling --sense none 2>&1)" || { echo "$out"; fail "analyze with es.cfg and the test name file"; }
    \rm -f "$npf"
    echo "$out"
    echo "$out" | grep -q "^Pedro pedro NP00V00" || fail "with <FixedClasses> pedro NP00V00, Pedro did not take NP00V00"
    echo "ok    the name classes: <FixedClasses> gives Pedro the class listed"
fi

if [ -f "$share/config/es-old.cfg" ]; then
    out="$(echo "Et dixo el rey." | analyze es-old.cfg --outlv dep --output freeling --nonec --sense none 2>&1)" || { echo "$out"; fail "FreeLing Old does not parse (es-old.cfg, --outlv dep)"; }
    echo "$out"
    echo "$out" | grep -q "dixo decir VMIS3S0" || fail "FreeLing Old's parse has no dixo read as decir"
    echo "ok    FreeLing Old parses"
fi
echo "ALL CHECKS PASSED"
