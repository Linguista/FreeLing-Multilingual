#!/usr/bin/env python3
# VERSION 1.1.0
#
# make-nfpm-config.py -- writes the nfpm configuration of the FreeLing
# Multilingual package from what build-freeling.sh left in the repository
# root: pkgroot/ (the files) and pkgdeps.txt (the distribution packages it
# needs).
#
# Usage, from the repository root:
#   packaging/make-nfpm-config.py RELEASE > nfpm-run.yaml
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

VERSION = "1.1.0"
PREFIX = "opt/freeling-multilingual"


def main():
    if len(sys.argv) != 2:
        sys.exit("usage: make-nfpm-config.py RELEASE")
    release = sys.argv[1]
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
            "by the affix rules, and users can set the classes of names. Every\n"
            "language FreeLing supports\n"
            "is included. Installed in /opt/freeling-multilingual, with its own\n"
            "copies of the ICU and Boost libraries it was built against."),
        "depends": deps,
        "contents": contents,
        # Debian, Ubuntu and Arch Linux: nothing generates en_US.UTF-8 by
        # itself, so the package does (Fedora's glibc-langpack-en and
        # openSUSE's glibc-locale carry it ready-made).
        "overrides": {"deb": {"scripts": {"postinstall": "./packaging/postinstall-deb.sh"}},
                      "archlinux": {"scripts": {"postinstall": "./packaging/postinstall-deb.sh"}}},
    }
    # nfpm reads YAML; JSON is YAML.
    json.dump(conf, sys.stdout, indent=1, ensure_ascii=False)
    sys.stdout.write("\n")


if __name__ == "__main__":
    main()
