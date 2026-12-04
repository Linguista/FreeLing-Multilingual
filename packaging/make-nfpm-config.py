#!/usr/bin/env python3
# VERSION 1.3.0
#
# make-nfpm-config.py -- writes the nfpm configuration of the FreeLing
# Multilingual package from what build-freeling.sh left in the repository
# root: pkgroot/ (the files) and pkgdeps.txt (the distribution packages it
# needs).
#
# Usage, from the repository root:
#   packaging/make-nfpm-config.py RELEASE > nfpm-run.yaml
#   packaging/make-nfpm-config.py RELEASE LANG > nfpm-data.yaml
# With LANG (es, en ...), the package of that language's data
# (freeling-multilingual-data-LANG, from pkgdata/LANG/): it holds no
# programs, so it is built once, for every architecture ("all") and every
# distribution, and needs the package freeling-multilingual.
# RELEASE is the package release, distribution included (1.fc44,
# 1~debian13, 1~ubuntu24.04), so that the packages of each distribution
# have names of their own. EXTRA_DEPENDS (space-separated) adds packages
# that no library dependency shows: the en_US.UTF-8 locale, in which
# FreeLing's "default" locale runs (glibc-langpack-en, locales).
# NFPM_ARCH names the machine as nfpm does (amd64, the default, or arm64);
# nfpm turns it into each format's own name (x86_64, aarch64).
#
# Everything goes into /opt/freeling-multilingual, which the package owns.
# Nothing is put in /usr or /usr/local, so the package can be installed
# beside any other FreeLing (a distribution's, or FreeLing for Chilean
# Spanish in /usr/local). Its programs find their libraries through run
# paths relative to themselves, so no library path of the system is
# changed.

import json
import os
import sys
from pathlib import Path

VERSION = "1.3.0"
PREFIX = "opt/freeling-multilingual"


LANGUAGE_NAMES = {
    "as": "Asturian", "ca": "Catalan (with Balearic and Valencian)",
    "cs": "Czech", "cy": "Welsh", "de": "German", "en": "English",
    "es": "Spanish (with Old Spanish and Argentine Spanish)", "fr": "French",
    "gl": "Galician", "hr": "Croatian", "it": "Italian",
    "nb": "Norwegian (Bokmal)", "pt": "Portuguese", "ru": "Russian",
    "sl": "Slovene",
}


def data_config(release, lang):
    root = Path("pkgdata") / lang
    if not (root / PREFIX).is_dir():
        sys.exit(f"no data for the language {lang} in {root}")
    name = LANGUAGE_NAMES.get(lang, lang)
    return {
        "name": f"freeling-multilingual-data-{lang}",
        "arch": "all",
        "platform": "linux",
        "version": "4.2.99",
        "release": release,
        "section": "science",
        "priority": "optional",
        "maintainer": "Scott Sadowsky <Linguista@users.noreply.github.com>",
        "vendor": "Scott Sadowsky",
        "homepage": "https://github.com/Linguista/FreeLing-Multilingual",
        "license": "AGPL-3.0-or-later",
        "description": (
            f"FreeLing Multilingual's data for {name}: dictionaries, models and\n"
            "rules, installed in /opt/freeling-multilingual/share/freeling. Needs\n"
            "the package freeling-multilingual."),
        "depends": ["freeling-multilingual"],
        "contents": [{"src": "./" + str(root / PREFIX), "dst": "/" + PREFIX, "type": "tree"}],
    }


def sign(conf):
    """Alpine Linux's apk installs only signed packages (an unsigned one is
    a "package file format error", even with --allow-untrusted): with
    APK_KEY (a private RSA key file) and APK_KEY_NAME (the public key's
    file name, as it goes in /etc/apk/keys), the apk packages are signed."""
    key = os.environ.get("APK_KEY", "")
    if key:
        conf["apk"] = {"signature": {"key_file": key, "key_name": os.environ.get("APK_KEY_NAME", "freeling-multilingual.rsa.pub")}}


def main():
    if len(sys.argv) not in (2, 3):
        sys.exit("usage: make-nfpm-config.py RELEASE [LANG]")
    release = sys.argv[1]
    if len(sys.argv) == 3:
        conf = data_config(release, sys.argv[2])
        sign(conf)
        json.dump(conf, sys.stdout, indent=1, ensure_ascii=False)
        sys.stdout.write("\n")
        return
    root = Path("pkgroot")
    deps = [l.strip() for l in Path("pkgdeps.txt").read_text().splitlines() if l.strip()]
    deps += [d for d in os.environ.get("EXTRA_DEPENDS", "").split() if d not in deps]
    contents = [{"src": "./" + str(root / PREFIX), "dst": "/" + PREFIX, "type": "tree"}]
    conf = {
        "name": "freeling-multilingual",
        "arch": os.environ.get("NFPM_ARCH", "amd64"),
        "platform": "linux",
        "version": "4.2.99",  # FreeLing's development source after 4.2 (its CMake says 4.3_devel)
        "release": release,
        "section": "science",
        "priority": "optional",
        "maintainer": "Scott Sadowsky <Linguista@users.noreply.github.com>",
        "vendor": "Scott Sadowsky",
        "homepage": "https://github.com/Linguista/FreeLing-Multilingual",
        "license": "AGPL-3.0-or-later",
        "description": (
            "FreeLing, the open-source language analysis tool suite of the TALP\n"
            "Research Center (Universitat Politecnica de Catalunya), built from its\n"
            "current source with a few fixes and additions: it builds with current\n"
            "compilers and on Windows with GCC, word sense annotation no longer\n"
            "aborts, multiwords marked ambiguous are decided by the tagger, the\n"
            "CoNLL output can carry tag probabilities, and a number's lemma can be\n"
            "the word itself (NumbersLemma=form), a known root is not taken apart\n"
            "by the affix rules, and users can set the classes of names. This\n"
            "package holds the programs and libraries; each language's data is a\n"
            "package of its own (freeling-multilingual-data-es, -en ...).\n"
            "Installed in /opt/freeling-multilingual, with its own\n"
            "copies of the ICU and Boost libraries it was built against."),
        "depends": deps,
        "contents": contents,
        # Debian, Ubuntu and Arch Linux: nothing generates en_US.UTF-8 by
        # itself, so the package does (Fedora's glibc-langpack-en and
        # openSUSE's glibc-locale carry it ready-made).
        "overrides": {"deb": {"scripts": {"postinstall": "./packaging/postinstall-deb.sh"}},
                      "archlinux": {"scripts": {"postinstall": "./packaging/postinstall-deb.sh"}}},
    }
    sign(conf)
    # nfpm reads YAML; JSON is YAML.
    json.dump(conf, sys.stdout, indent=1, ensure_ascii=False)
    sys.stdout.write("\n")


if __name__ == "__main__":
    main()
